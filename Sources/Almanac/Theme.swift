import SwiftUI

/// Mono — Almanac's design language, v3, per Noah: black and white,
/// minimalistic, monospaced like the plain wire edition, no italics,
/// no accent colors. Personality lives in the custom line icons.
enum Mono {
    static let paper = Color.white
    static let ink   = Color(hex: 0x111111)
    static let dim   = Color(hex: 0x6B6B6B)
    static let faint = Color(hex: 0xA6A6A6)
    static let rule  = Color(hex: 0xE5E5E5)
    static let wash  = Color(hex: 0xF6F6F6)   // input wells

    // Hex strings for the email renderer (single source of truth).
    enum Hex {
        static let paper = "#FFFFFF", ink = "#111111", dim = "#6B6B6B"
        static let faint = "#A6A6A6", rule = "#E5E5E5", wash = "#F6F6F6"
    }

    static func type(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .monospaced)
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255)
    }
}
