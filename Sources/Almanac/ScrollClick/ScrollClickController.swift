import Foundation

/// Ported from ~/Developer/ScrollClick, adapted to read live settings from
/// `AlmanacSettings` (UserDefaults-backed) instead of a separate AppState object,
/// matching how the rest of Almanac's settings are wired.
final class ScrollClickController {
    private var tracker: VelocityTracker
    private let hapticPerformer: HapticPerforming

    init(tracker: VelocityTracker = VelocityTracker(), hapticPerformer: HapticPerforming) {
        self.tracker = tracker
        self.hapticPerformer = hapticPerformer
    }

    /// Feed a raw scroll delta (points) at a timestamp (seconds).
    /// Fires one haptic pulse per detent crossing, only while enabled in Settings.
    func handleScrollDelta(_ delta: Double, at timestamp: TimeInterval) {
        guard AlmanacSettings.scrollClickEnabled else { return }
        let crossings = tracker.addScrollDelta(delta, at: timestamp)
        guard crossings > 0 else { return }
        for _ in 0..<crossings {
            hapticPerformer.performHaptic(
                pattern: AlmanacSettings.scrollClickPattern,
                intensity: AlmanacSettings.scrollClickIntensity
            )
        }
    }
}
