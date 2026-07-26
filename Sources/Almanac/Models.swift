import Foundation

/// One morning's edition — everything the panel shows and the email carries.
struct Brief: Codable {
    var dateKey: String            // "2026-07-12", the morning it belongs to
    var generatedAt: Date
    var edition: Int               // No. counter since first run
    var lead: String               // composed morning-line prose

    var weather: WeatherBlock?
    var alertHeadline: String?     // active NWS alert, if any

    var events: [DayEvent]
    var tasks: [TaskLine]
    var miles: MilesBlock?
    var inbox: [InboxLine]
    var inboxConnected: Bool
    var inboxError: String? = nil  // scan failure, surfaced instead of silent
    var news: NewsBlock? = nil
    var pick: DesignPick

    var sunrise: String?
    var sunset: String?
    var moonName: String
    var placeLabel: String

    var emailSent: Bool = false
}

struct WeatherBlock: Codable {
    var now: Int
    var high: Int
    var low: Int
    var summary: String            // "Partly cloudy"
    var rainWindow: String?        // "Rain likely 2–5pm"
    var uvMax: Int?
    var symbol: String             // SF Symbol for the panel
}

struct DayEvent: Codable, Identifiable {
    var id: String { time + title }
    var time: String               // "9:30 AM" or "All day"
    var title: String
    var location: String?
    var isAllDay: Bool
}

struct TaskLine: Codable, Identifiable {
    var id: String { title + (dueLabel ?? "") }
    var title: String
    var dueLabel: String?          // "Today", "Jul 10"
    var overdue: Bool
}

struct MilesBlock: Codable {
    var weekMiles: Double
    var goal: Double
    var note: String               // pace judgment, composed
    var lastActivity: String?      // "4.1 mi walk, yesterday"
}

struct InboxLine: Codable, Identifiable {
    var id: String { fromEmail + subject }
    var fromName: String
    var fromEmail: String
    var subject: String
    var ageLabel: String           // "2h", "yesterday"
}

struct NewsBlock: Codable {
    var summary: String            // on-device model's take, or the fallback headline list
    var headlines: [String]        // raw top headlines, grounding for the summary
    var onDevice: Bool             // true when Apple Intelligence actually wrote `summary`
}

struct DesignPick: Codable {
    var category: String           // "Type foundry", "Archive", ...
    var title: String
    var url: String
    var blurb: String              // one sharp line on why it's worth a minute
}

// MARK: - Settings

/// Light wrapper over UserDefaults; the Gmail app password lives in Keychain.
struct AlmanacSettings {
    private static let d = UserDefaults.standard

    static var city: String {
        get { d.string(forKey: "almanac.city") ?? "Biloxi" }
        set { d.set(newValue, forKey: "almanac.city") }
    }
    static var latitude: Double {
        get { d.double(forKey: "almanac.lat") }
        set { d.set(newValue, forKey: "almanac.lat") }
    }
    static var longitude: Double {
        get { d.double(forKey: "almanac.lon") }
        set { d.set(newValue, forKey: "almanac.lon") }
    }
    static var placeLabel: String {
        get { d.string(forKey: "almanac.place") ?? "Biloxi, Mississippi" }
        set { d.set(newValue, forKey: "almanac.place") }
    }
    /// Minutes after midnight when the brief generates and sends (default 5:45).
    static var deliveryMinute: Int {
        get { d.object(forKey: "almanac.deliveryMinute") as? Int ?? 345 }
        set { d.set(newValue, forKey: "almanac.deliveryMinute") }
    }
    static var weeklyGoalMiles: Double {
        get { d.object(forKey: "almanac.goalMiles") as? Double ?? 15 }
        set { d.set(newValue, forKey: "almanac.goalMiles") }
    }
    static var gmailAddress: String {
        get { d.string(forKey: "almanac.gmail") ?? "" }
        set { d.set(newValue, forKey: "almanac.gmail") }
    }
    static var recipient: String {
        get {
            let r = d.string(forKey: "almanac.recipient") ?? ""
            return r.isEmpty ? gmailAddress : r
        }
        set { d.set(newValue, forKey: "almanac.recipient") }
    }
    static var firstDayKey: String? {
        get { d.string(forKey: "almanac.firstDay") }
        set { d.set(newValue, forKey: "almanac.firstDay") }
    }

    /// ScrollClick: haptic tap on every scroll detent. Opt-in, off by default.
    static var scrollClickEnabled: Bool {
        get { d.bool(forKey: "almanac.scrollClick.enabled") }
        set { d.set(newValue, forKey: "almanac.scrollClick.enabled") }
    }
    static var scrollClickPattern: HapticPattern {
        get { HapticPattern(rawValue: d.string(forKey: "almanac.scrollClick.pattern") ?? "") ?? .generic }
        set { d.set(newValue.rawValue, forKey: "almanac.scrollClick.pattern") }
    }
    static var scrollClickIntensity: Int {
        get {
            d.object(forKey: "almanac.scrollClick.intensity") != nil
                ? HapticIntensity.clamp(d.integer(forKey: "almanac.scrollClick.intensity"))
                : HapticIntensity.default
        }
        set { d.set(HapticIntensity.clamp(newValue), forKey: "almanac.scrollClick.intensity") }
    }

    static func dateKey(_ date: Date = Date()) -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: date)
    }

    /// Edition number: days since the first brief, one-based.
    static func edition(for date: Date = Date()) -> Int {
        let today = dateKey(date)
        guard let first = firstDayKey else {
            firstDayKey = today
            return 1
        }
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        guard let a = f.date(from: first), let b = f.date(from: today) else { return 1 }
        return (Calendar.current.dateComponents([.day], from: a, to: b).day ?? 0) + 1
    }
}

// MARK: - Keychain (Gmail app password)

enum Keychain {
    private static let service = "com.noahmurphy.almanac"
    private static let account = "gmail-app-password"

    static func savePassword(_ password: String) {
        let data = Data(password.utf8)
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
        SecItemDelete(query as CFDictionary)
        guard !password.isEmpty else { return }
        var add = query
        add[kSecValueData as String] = data
        SecItemAdd(add as CFDictionary, nil)
    }

    static func loadPassword() -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }
}

// MARK: - Brief persistence

enum BriefStore {
    static var directory: URL {
        let url = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Almanac")
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    static func url(for dateKey: String) -> URL {
        directory.appendingPathComponent("brief-\(dateKey).json")
    }

    static func load(dateKey: String) -> Brief? {
        guard let data = try? Data(contentsOf: url(for: dateKey)) else { return nil }
        return try? JSONDecoder().decode(Brief.self, from: data)
    }

    static func save(_ brief: Brief) {
        guard let data = try? JSONEncoder().encode(brief) else { return }
        try? data.write(to: url(for: brief.dateKey), options: .atomic)
    }
}
