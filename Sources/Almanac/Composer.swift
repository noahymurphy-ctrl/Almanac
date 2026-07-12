import Foundation

/// Turns the morning's raw facts into the Almanac's voice: a short lead
/// with actual judgment in it, plus the miles note. No template smell —
/// sentences are chosen by condition and vary day to day.
enum Composer {
    static func compose(events: [DayEvent], tasks: [TaskLine], weather: WeatherBlock?,
                        alert: String?, miles: MilesBlock?, sunrise: String?) -> (lead: String, milesNote: String) {
        var sentences: [String] = []
        let day = Calendar.current.component(.day, from: Date())

        // Storms outrank everything on the Gulf.
        if let alert {
            sentences.append("A \(alert.lowercased()) is in effect — worth a look before you plan anything outdoors.")
        }

        // The shape of the day.
        let timed = events.filter { !$0.isAllDay }
        if let first = timed.first {
            switch timed.count {
            case 1:
                sentences.append("One appointment today: \(first.title) at \(first.time.lowercased()).")
            case 2:
                sentences.append("Two appointments today, the first at \(first.time.lowercased()).")
            default:
                sentences.append("A fuller day — \(spelled(timed.count)) appointments, starting at \(first.time.lowercased()).")
            }
        } else if events.isEmpty {
            sentences.append(["Nothing on the calendar — the day is yours to shape.",
                              "A clear calendar today; whatever gets done is your choosing.",
                              "No appointments today. Blank pages are the good kind."][day % 3])
        }

        // Weather, framed around the walk.
        if let w = weather {
            if let rain = w.rainWindow {
                sentences.append("\(rain) — the dry hours are your window for miles.")
            } else if w.high >= 95 {
                sentences.append("Heat builds to \(w.high)° — get the miles in before the sun is serious.")
            } else if alert == nil {
                sentences.append("\(w.summary), \(w.now)° now and topping out near \(w.high)°.")
            }
        }

        // What's slipping.
        let overdue = tasks.filter(\.overdue)
        if overdue.count == 1 {
            sentences.append("One reminder has slipped past due: “\(overdue[0].title)”.")
        } else if overdue.count > 1 {
            sentences.append("\(spelled(overdue.count).capitalized) reminders have slipped past due — five minutes clears them.")
        } else if !tasks.isEmpty {
            sentences.append(tasks.count == 1
                ? "One task on the list today."
                : "\(spelled(tasks.count).capitalized) tasks are due today; nothing overdue.")
        }

        let lead = sentences.prefix(4).joined(separator: " ")

        let note = miles.map { milesNote(weekMiles: $0.weekMiles, goal: $0.goal) } ?? ""
        return (lead, note)
    }

    /// Honest pace judgment against the weekly goal (also used when the
    /// panel refreshes miles mid-day).
    static func milesNote(weekMiles: Double, goal: Double) -> String {
        let weekday = Calendar.current.component(.weekday, from: Date())  // Sun=1
        let daysIn = weekday == 1 ? 7 : weekday - 1                        // Monday-start
        let expected = goal * Double(daysIn) / 7.0
        let remaining = max(0, goal - weekMiles)
        if weekMiles >= goal {
            return "Goal met — anything more is gravy."
        } else if weekMiles >= expected {
            return String(format: "Ahead of pace. %.1f mi to go by Sunday.", remaining)
        } else if daysIn >= 6 {
            return String(format: "%.1f mi needed by Sunday — it comes down to today.", remaining)
        } else {
            let perDay = remaining / Double(8 - daysIn)
            return String(format: "A touch behind pace — about %.1f mi a day closes it.", perDay)
        }
    }

    /// Subject line for the email — dateline plus the single most useful fact.
    static func subject(for brief: Brief) -> String {
        let date = Date().formatted(.dateTime.weekday(.wide).month(.wide).day())
        if let alert = brief.alertHeadline { return "☀︎ \(date) — \(alert)" }
        if let first = brief.events.first(where: { !$0.isAllDay }) {
            return "☀︎ \(date) — first up: \(first.title) at \(first.time.lowercased())"
        }
        if let w = brief.weather { return "☀︎ \(date) — \(w.summary.lowercased()), high \(w.high)°" }
        return "☀︎ \(date)"
    }

    private static func spelled(_ n: Int) -> String {
        let words = ["zero", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine"]
        return n < words.count ? words[n] : String(n)
    }
}
