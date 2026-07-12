import EventKit
import Foundation

/// One-shot data gatherers for the morning brief: calendar + reminders,
/// weather + NWS alerts, and the Strava cache BeamBoard already syncs.

// MARK: - Calendar & Reminders

@MainActor
final class DayGatherer {
    static let shared = DayGatherer()
    private let store = EKEventStore()
    private(set) var calendarAuthorized = false
    private(set) var remindersAuthorized = false

    func requestAccess() async {
        calendarAuthorized = (try? await store.requestFullAccessToEvents()) ?? false
        remindersAuthorized = (try? await store.requestFullAccessToReminders()) ?? false
    }

    /// Today's events, sorted, formatted for the brief.
    func todayEvents() -> [DayEvent] {
        guard calendarAuthorized else { return [] }
        let cal = Calendar.current
        let start = cal.startOfDay(for: Date())
        let end = cal.date(byAdding: .day, value: 1, to: start)!
        let pred = store.predicateForEvents(withStart: start, end: end, calendars: nil)
        let fmt = DateFormatter()
        fmt.dateFormat = "h:mm a"
        return store.events(matching: pred)
            .sorted { $0.startDate < $1.startDate }
            .map { e in
                DayEvent(time: e.isAllDay ? "All day" : fmt.string(from: e.startDate),
                         title: e.title ?? "Untitled",
                         location: e.location?.components(separatedBy: "\n").first,
                         isAllDay: e.isAllDay)
            }
    }

    /// Reminders due today or overdue (the ones quietly slipping).
    func dueTasks() async -> [TaskLine] {
        guard remindersAuthorized else { return [] }
        let pred = store.predicateForIncompleteReminders(withDueDateStarting: nil, ending: nil, calendars: nil)
        let reminders = await withCheckedContinuation { cont in
            store.fetchReminders(matching: pred) { cont.resume(returning: $0 ?? []) }
        }
        let cal = Calendar.current
        let now = Date()
        let endOfDay = cal.date(byAdding: .day, value: 1, to: cal.startOfDay(for: now))!

        var lines: [TaskLine] = []
        for r in reminders {
            guard let c = r.dueDateComponents, let due = cal.date(from: c) else { continue }
            guard due < endOfDay else { continue }   // today or earlier only
            let overdue = due < cal.startOfDay(for: now)
                || (c.hour != nil && due < now && cal.isDateInToday(due) == false)
            let label: String
            if cal.isDateInToday(due) {
                label = c.hour != nil ? DateFormatter.localizedString(from: due, dateStyle: .none, timeStyle: .short) : "Today"
            } else {
                label = due.formatted(.dateTime.month(.abbreviated).day())
            }
            lines.append(TaskLine(title: r.title ?? "Untitled",
                                  dueLabel: label,
                                  overdue: overdue || due < cal.startOfDay(for: now)))
        }
        // Overdue first, then by title; cap so the brief stays a brief.
        return Array(lines.sorted { ($0.overdue ? 0 : 1, $0.title) < ($1.overdue ? 0 : 1, $1.title) }.prefix(8))
    }
}

// MARK: - Weather + alerts (Open-Meteo + NWS, no keys)

enum WeatherGatherer {
    struct Result {
        var block: WeatherBlock?
        var sunrise: String?
        var sunset: String?
        var alertHeadline: String?
    }

    static func fetch(lat: Double, lon: Double) async -> Result {
        var result = Result()
        var comps = URLComponents(string: "https://api.open-meteo.com/v1/forecast")!
        comps.queryItems = [
            .init(name: "latitude", value: String(lat)),
            .init(name: "longitude", value: String(lon)),
            .init(name: "current", value: "temperature_2m,weather_code"),
            .init(name: "daily", value: "temperature_2m_max,temperature_2m_min,sunrise,sunset,uv_index_max"),
            .init(name: "hourly", value: "temperature_2m,precipitation_probability"),
            .init(name: "temperature_unit", value: "fahrenheit"),
            .init(name: "timezone", value: "auto"),
            .init(name: "forecast_days", value: "1"),
        ]
        if let url = comps.url,
           let (data, _) = try? await URLSession.shared.data(from: url),
           let f = try? JSONDecoder().decode(Forecast.self, from: data) {
            let (symbol, text) = describe(code: f.current.weather_code)
            result.block = WeatherBlock(
                now: Int(f.current.temperature_2m.rounded()),
                high: Int((f.daily.temperature_2m_max.first ?? 0).rounded()),
                low: Int((f.daily.temperature_2m_min.first ?? 0).rounded()),
                summary: text,
                rainWindow: rainWindow(times: f.hourly.time,
                                       probs: f.hourly.precipitation_probability ?? []),
                uvMax: f.daily.uv_index_max?.first.map { Int($0.rounded()) },
                symbol: symbol)
            result.sunrise = f.daily.sunrise.first.flatMap(clockTime)
            result.sunset = f.daily.sunset.first.flatMap(clockTime)
        }
        result.alertHeadline = await nwsAlert(lat: lat, lon: lon)
        return result
    }

    /// Most severe active NWS alert headline for the point, if any.
    private static func nwsAlert(lat: Double, lon: Double) async -> String? {
        var req = URLRequest(url: URL(string: "https://api.weather.gov/alerts/active?point=\(lat),\(lon)")!)
        req.setValue("Almanac macOS app (personal use)", forHTTPHeaderField: "User-Agent")
        guard let (data, _) = try? await URLSession.shared.data(for: req),
              let decoded = try? JSONDecoder().decode(NWSAlerts.self, from: data) else { return nil }
        let rank = ["Extreme": 0, "Severe": 1, "Moderate": 2, "Minor": 3]
        return decoded.features
            .map(\.properties)
            .filter { $0.event?.localizedCaseInsensitiveContains("test") != true }
            .sorted { rank[$0.severity ?? "", default: 4] < rank[$1.severity ?? "", default: 4] }
            .first?.event
    }

    /// First stretch of >=50% rain probability today, as a human line.
    static func rainWindow(times: [String], probs: [Int]) -> String? {
        let fmt = DateFormatter()
        fmt.dateFormat = "yyyy-MM-dd'T'HH:mm"
        fmt.locale = Locale(identifier: "en_US_POSIX")
        let labelFmt = DateFormatter()
        labelFmt.dateFormat = "ha"
        let now = Date()
        var start: Date?, end: Date?
        for (i, t) in times.enumerated() {
            guard i < probs.count, let date = fmt.date(from: t), date >= now else { continue }
            if probs[i] >= 50 {
                if start == nil { start = date }
                end = date.addingTimeInterval(3600)
            } else if start != nil { break }
        }
        guard let s = start, let e = end else { return nil }
        let a = labelFmt.string(from: s).lowercased()
        let b = labelFmt.string(from: e).lowercased()
        return a == b ? "Rain likely around \(a)" : "Rain likely \(a)–\(b)"
    }

    static func moonName(_ date: Date = Date()) -> String {
        let newMoonEpoch = 947_182_440.0
        let synodic = 29.530588853
        let age = (date.timeIntervalSince1970 - newMoonEpoch)
            .truncatingRemainder(dividingBy: synodic * 86400) / 86400
        let names = ["New moon", "Waxing crescent", "First quarter", "Waxing gibbous",
                     "Full moon", "Waning gibbous", "Last quarter", "Waning crescent"]
        return names[Int((age / synodic * 8).rounded()) % 8]
    }

    static func geocode(city: String) async -> (lat: Double, lon: Double, label: String)? {
        var comps = URLComponents(string: "https://geocoding-api.open-meteo.com/v1/search")!
        comps.queryItems = [.init(name: "name", value: city), .init(name: "count", value: "1")]
        guard let url = comps.url,
              let (data, _) = try? await URLSession.shared.data(from: url),
              let decoded = try? JSONDecoder().decode(Geocode.self, from: data),
              let first = decoded.results?.first else { return nil }
        var label = first.name
        if let admin = first.admin1 { label += ", \(admin)" }
        return (first.latitude, first.longitude, label)
    }

    private static func clockTime(_ iso: String) -> String? {
        let inFmt = DateFormatter()
        inFmt.dateFormat = "yyyy-MM-dd'T'HH:mm"
        inFmt.locale = Locale(identifier: "en_US_POSIX")
        guard let date = inFmt.date(from: iso) else { return nil }
        let out = DateFormatter()
        out.dateFormat = "h:mm a"
        return out.string(from: date)
    }

    static func describe(code: Int) -> (symbol: String, text: String) {
        switch code {
        case 0: return ("sun.max", "Clear")
        case 1, 2: return ("cloud.sun", "Partly cloudy")
        case 3: return ("cloud", "Overcast")
        case 45, 48: return ("cloud.fog", "Foggy")
        case 51...57: return ("cloud.drizzle", "Drizzle")
        case 61...67: return ("cloud.rain", "Rain")
        case 71...77: return ("cloud.snow", "Snow")
        case 80...82: return ("cloud.heavyrain", "Showers")
        case 95...99: return ("cloud.bolt.rain", "Thunderstorms")
        default: return ("cloud", "Mixed sky")
        }
    }

    private struct Forecast: Codable {
        struct Current: Codable { let temperature_2m: Double; let weather_code: Int }
        struct Daily: Codable {
            let temperature_2m_max: [Double]
            let temperature_2m_min: [Double]
            let sunrise: [String]
            let sunset: [String]
            let uv_index_max: [Double]?
        }
        struct Hourly: Codable {
            let time: [String]
            let temperature_2m: [Double]
            let precipitation_probability: [Int]?
        }
        let current: Current, daily: Daily, hourly: Hourly
    }
    private struct NWSAlerts: Codable {
        struct Feature: Codable { let properties: Props }
        struct Props: Codable { let event: String?; let severity: String? }
        let features: [Feature]
    }
    private struct Geocode: Codable {
        struct Place: Codable {
            let name: String
            let latitude: Double
            let longitude: Double
            let admin1: String?
        }
        let results: [Place]?
    }
}

// MARK: - Strava (reads the cache BeamBoard's hourly sync maintains)

enum StravaGatherer {
    static let cachePath = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("LifeDash/strava.json")

    struct Activity: Codable {
        let name: String
        let sport_type: String
        let start_local: String
        let distance_miles: Double
    }

    /// Sports that count toward the walk/run weekly goal (rides would swamp it).
    private static func onFoot(_ sport: String) -> Bool {
        let s = sport.lowercased()
        return s.contains("run") || s.contains("walk") || s.contains("hike")
    }

    /// Foot miles logged this week (Monday start) plus the latest outing.
    static func weekMiles(goal: Double) -> MilesBlock? {
        guard let data = try? Data(contentsOf: cachePath),
              let acts = try? JSONDecoder().decode([Activity].self, from: data) else { return nil }
        let fmt = DateFormatter()
        fmt.dateFormat = "yyyy-MM-dd'T'HH:mm:ss"
        fmt.locale = Locale(identifier: "en_US_POSIX")
        var cal = Calendar.current
        cal.firstWeekday = 2   // Monday, so weekend miles count toward the ring
        let weekStart = cal.dateInterval(of: .weekOfYear, for: Date())?.start ?? Date()

        var total = 0.0
        var last: (String, Double, Date)?
        for a in acts {
            guard let date = fmt.date(from: a.start_local), onFoot(a.sport_type) else { continue }
            if date >= weekStart { total += a.distance_miles }
            if last == nil || date > last!.2 {
                last = (a.sport_type.lowercased(), a.distance_miles, date)
            }
        }
        var lastLabel: String?
        if let (sport, miles, date) = last {
            let cal2 = Calendar.current
            let when = cal2.isDateInToday(date) ? "today"
                : cal2.isDateInYesterday(date) ? "yesterday"
                : date.formatted(.dateTime.weekday(.wide))
            lastLabel = String(format: "%.1f mi %@, %@", miles, sport, when)
        }
        return MilesBlock(weekMiles: (total * 10).rounded() / 10,
                          goal: goal,
                          note: "",          // Composer fills judgment in
                          lastActivity: lastLabel)
    }
}
