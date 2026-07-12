import SwiftUI

/// Tidewater — Almanac's design language.
///
/// A Gulf Coast morning, set in type: oyster paper, pre-dawn ink,
/// a brass sun coming up over the water. Everything in the app and
/// the email draws from these values; change them here, not inline.
enum Tidewater {
    // MARK: Palette
    static let paper     = Color(hex: 0xF9F5EB)   // oyster-shell paper
    static let paperDeep = Color(hex: 0xEFE8D8)   // page surround / wells
    static let ink       = Color(hex: 0x22303C)   // pre-dawn navy ink
    static let inkSoft   = Color(hex: 0x44525E)   // secondary text
    static let haze      = Color(hex: 0x77828C)   // gulf haze, tertiary
    static let brass     = Color(hex: 0xA9762B)   // sunrise brass, accents
    static let brassPale = Color(hex: 0xC99A4B)   // brass highlight
    static let clay      = Color(hex: 0xAA4327)   // storm clay, alerts/overdue
    static let tidepool  = Color(hex: 0x3E6E64)   // progress / good news
    static let rule      = Color(hex: 0xD8CDB6)   // hairline rules

    // Hex strings for the email renderer (single source of truth).
    enum Hex {
        static let paper = "#F9F5EB", paperDeep = "#EFE8D8"
        static let ink = "#22303C", inkSoft = "#44525E", haze = "#77828C"
        static let brass = "#A9762B", brassPale = "#C99A4B"
        static let clay = "#AA4327", tidepool = "#3E6E64", rule = "#D8CDB6"
        static let track = "#E4DBC6"
    }

    // MARK: Type (New York via .serif design)
    static func label(_ size: CGFloat = 10) -> Font {
        .system(size: size, weight: .semibold).width(.expanded)
    }
    static func serif(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .serif)
    }
    static func figures(_ size: CGFloat, _ weight: Font.Weight = .medium) -> Font {
        .system(size: size, weight: weight, design: .serif).monospacedDigit()
    }
}

/// Midnight — the app's own dress, after stoic: near-black calm, warm
/// off-white serif, one sand accent, everything lowercase and unhurried.
/// (The HTML email keeps the Tidewater broadsheet look; this is the panel.)
enum Midnight {
    static let void     = Color(hex: 0x0D0E11)   // window ground
    static let card     = Color(hex: 0x16171C)   // section cards
    static let cardEdge = Color(hex: 0x25262C)   // 1px card edges
    static let text     = Color(hex: 0xECE9E1)   // warm off-white
    static let dim      = Color(hex: 0x9B9891)   // secondary
    static let faint    = Color(hex: 0x686660)   // labels, whispers
    static let sand     = Color(hex: 0xD5C7A9)   // the one accent
    static let clay     = Color(hex: 0xCC7053)   // overdue / alerts, softened
    static let sage     = Color(hex: 0x93B2A2)   // progress, good news
}

extension Color {
    init(hex: UInt32) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255)
    }
}

/// Letterspaced small-caps section label, the almanac's signature.
struct SectionLabel: View {
    let text: String
    var color: Color = Tidewater.brass
    var body: some View {
        Text(text.uppercased())
            .font(Tidewater.label())
            .kerning(2.2)
            .foregroundStyle(color)
    }
}

/// Thin ruled line used between sections.
struct Rule: View {
    var body: some View {
        Rectangle().fill(Tidewater.rule).frame(height: 1)
    }
}
