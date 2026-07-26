import AppKit

/// Ported from ~/Developer/ScrollClick — global scroll-wheel/trackpad monitor.
final class ScrollMonitor {
    private var monitor: Any?
    private let onScroll: (Double, TimeInterval) -> Void

    init(onScroll: @escaping (Double, TimeInterval) -> Void) {
        self.onScroll = onScroll
    }

    func start() {
        guard monitor == nil else { return }
        monitor = NSEvent.addGlobalMonitorForEvents(matching: .scrollWheel) { [weak self] event in
            self?.onScroll(Double(event.scrollingDeltaY), event.timestamp)
        }
    }

    func stop() {
        if let monitor {
            NSEvent.removeMonitor(monitor)
        }
        monitor = nil
    }

    deinit {
        stop()
    }
}
