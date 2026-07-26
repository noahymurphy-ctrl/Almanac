import Foundation

/// Ported from ~/Developer/ScrollClick — built-in Taptic Engine textures.
enum HapticPattern: String, CaseIterable, Codable, Identifiable {
    case generic, alignment, levelChange

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .generic: return "Standard Tap"
        case .alignment: return "Soft Tap"
        case .levelChange: return "Double Tap"
        }
    }
}

enum HapticIntensity {
    static let range: ClosedRange<Int> = 1...10
    static let `default`: Int = 3

    /// Seconds between repeated pulses within one intensity burst. Pulses fired closer together
    /// than this get coalesced by the Taptic Engine into what feels like a single tap, which is
    /// why intensity must space pulses out rather than fire them back-to-back with zero delay.
    static let pulseInterval: Double = 0.06

    static func clamp(_ value: Int) -> Int {
        min(range.upperBound, max(range.lowerBound, value))
    }
}

protocol HapticPerforming: AnyObject {
    /// `intensity` is a pulse count in `HapticIntensity.range` (1...10) — the public haptic
    /// API has no true strength control, so a stronger feel is simulated by repeating the pulse.
    func performHaptic(pattern: HapticPattern, intensity: Int)
}
