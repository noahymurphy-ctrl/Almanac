import SwiftUI

/// Section marks, one per Brief section — SF Symbols, matching how
/// Ticker/Pacer mark their own sections and controls. Replaces the old
/// hand-drawn line glyphs as part of the move to the shared Carbide look.
enum Glyph: String {
    case sun, cloud, calendar, check, route, mail, book, gear, bell, refresh

    var systemName: String {
        switch self {
        case .sun: return "sun.max"
        case .cloud: return "cloud.fill"
        case .calendar: return "calendar"
        case .check: return "checkmark.circle"
        case .route: return "figure.walk"
        case .mail: return "envelope"
        case .book: return "book.closed"
        case .gear: return "gearshape"
        case .bell: return "bell.fill"
        case .refresh: return "arrow.triangle.2.circlepath"
        }
    }
}

/// A sized, colored glyph ready to sit beside a label.
struct GlyphView: View {
    let glyph: Glyph
    var size: CGFloat = 13
    var color: Color = Theme.chalk
    var body: some View {
        Image(systemName: glyph.systemName)
            .font(.system(size: size, weight: .medium))
            .foregroundStyle(color)
            .frame(width: size, height: size)
    }
}
