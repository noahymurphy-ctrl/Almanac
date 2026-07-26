import AppKit
import SwiftUI

/// Menu-bar-only app, InkBonsai-style: a status item whose icon is the
/// Tidewater sun-over-horizon mark, and a self-dismissing panel that
/// holds the day's edition.
final class BriefPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override func resignKey() {
        super.resignKey()
        orderOut(nil)
    }
    override func cancelOperation(_ sender: Any?) { orderOut(nil) }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private var panel: BriefPanel!
    private var engine: BriefEngine!

    private let hapticEngine = HapticEngine()
    private lazy var scrollClickController = ScrollClickController(hapticPerformer: hapticEngine)
    private lazy var scrollMonitor = ScrollMonitor { [weak self] delta, timestamp in
        self?.scrollClickController.handleScrollDelta(delta, at: timestamp)
    }

    private let panelSize = NSSize(width: 384, height: 620)

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        Theme.registerFonts()

        engine = BriefEngine()
        // Global monitor starts unconditionally; ScrollClickController itself
        // gates on AlmanacSettings.scrollClickEnabled, so this is a no-op
        // until the user turns it on in Settings.
        scrollMonitor.start()

        panel = BriefPanel(
            contentRect: NSRect(origin: .zero, size: panelSize),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.level = .popUpMenu
        panel.isReleasedWhenClosed = false
        panel.hidesOnDeactivate = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.contentView = NSHostingView(
            rootView: BriefView(engine: engine)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(Theme.chalk.opacity(0.11), lineWidth: 1)
                )
        )

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = statusItem.button {
            button.image = Self.menuBarIcon()
            button.action = #selector(togglePanel(_:))
            button.target = self
        }

        Task { await engine.start() }
    }

    @objc private func togglePanel(_ sender: Any?) {
        if panel.isVisible { panel.orderOut(sender) } else { showPanel() }
    }

    private func showPanel() {
        engine.refreshMiles()
        Task { await engine.refreshInbox() }
        guard let screen = statusItem.button?.window?.screen ?? NSScreen.main else { return }
        let visible = screen.visibleFrame
        let anchorX = statusItem.button?.window?.frame.midX ?? visible.maxX
        var x = anchorX - panelSize.width / 2
        x = min(max(x, visible.minX + 8), visible.maxX - panelSize.width - 8)
        let y = max(visible.maxY - panelSize.height - 6, visible.minY + 8)
        panel.setFrame(NSRect(x: x, y: y, width: panelSize.width, height: panelSize.height), display: true)
        panel.makeKeyAndOrderFront(nil)
    }

    /// 18pt template mark: the sun coming up over the tide line.
    static func menuBarIcon() -> NSImage {
        let side: CGFloat = 18
        let image = NSImage(size: NSSize(width: side, height: side), flipped: false) { rect in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return true }
            ctx.setFillColor(NSColor.black.cgColor)
            ctx.setStrokeColor(NSColor.black.cgColor)

            let horizonY: CGFloat = 6
            // Half sun above the horizon
            ctx.addArc(center: CGPoint(x: 9, y: horizonY), radius: 4.4,
                       startAngle: 0, endAngle: .pi, clockwise: false)
            ctx.closePath()
            ctx.fillPath()
            // Rays
            ctx.setLineWidth(1.3)
            ctx.setLineCap(.round)
            for angle in stride(from: 30.0, through: 150.0, by: 40.0) {
                let rad = angle * .pi / 180
                let from = CGPoint(x: 9 + cos(rad) * 6.2, y: horizonY + sin(rad) * 6.2)
                let to = CGPoint(x: 9 + cos(rad) * 8.0, y: horizonY + sin(rad) * 8.0)
                ctx.move(to: from)
                ctx.addLine(to: to)
                ctx.strokePath()
            }
            // Tide line
            ctx.setLineWidth(1.5)
            ctx.move(to: CGPoint(x: 2, y: horizonY))
            ctx.addLine(to: CGPoint(x: 16, y: horizonY))
            ctx.strokePath()
            // A shorter second line beneath — the reflection
            ctx.setLineWidth(1.0)
            ctx.move(to: CGPoint(x: 6, y: horizonY - 3))
            ctx.addLine(to: CGPoint(x: 12, y: horizonY - 3))
            ctx.strokePath()
            return true
        }
        image.isTemplate = true
        return image
    }
}

@main
@MainActor
struct AlmanacMain {
    static func main() {
        // Design-iteration mode: print a sample edition's HTML and exit.
        if CommandLine.arguments.contains("--render-sample") {
            print(EmailRenderer.render(SampleBrief.make()))
            return
        }
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.run()
    }
}

/// A plausible morning, for previewing the email design.
enum SampleBrief {
    static func make() -> Brief {
        Brief(
            dateKey: AlmanacSettings.dateKey(),
            generatedAt: Date(),
            edition: 1,
            lead: "Two appointments today, the first at 9:30am. Rain likely 2–5pm — the dry hours are your window for miles. One reminder has slipped past due: “Renew car registration”.",
            weather: WeatherBlock(now: 82, high: 91, low: 78, summary: "Partly cloudy",
                                  rainWindow: "Rain likely 2pm–5pm", uvMax: 9, symbol: "cloud.sun"),
            alertHeadline: nil,
            events: [
                DayEvent(time: "9:30 AM", title: "Dentist — Dr. Boudreaux", location: "Pass Road", isAllDay: false),
                DayEvent(time: "6:00 PM", title: "Dinner with Mom", location: nil, isAllDay: false),
            ],
            tasks: [
                TaskLine(title: "Renew car registration", dueLabel: "Jul 8", overdue: true),
                TaskLine(title: "Water the porch plants", dueLabel: "Today", overdue: false),
                TaskLine(title: "Call about the water bill", dueLabel: "Today", overdue: false),
            ],
            miles: MilesBlock(weekMiles: 6.4, goal: 15,
                              note: "A touch behind pace — about 2.9 mi a day closes it.",
                              lastActivity: "4.1 mi walk, yesterday"),
            inbox: [
                InboxLine(fromName: "Sarah Delacroix", fromEmail: "s@example.com",
                          subject: "Re: Saturday — are we still on?", ageLabel: "3h ago"),
                InboxLine(fromName: "Coastal Family Pharmacy", fromEmail: "rx@example.com",
                          subject: "Your schedule for next week", ageLabel: "yesterday"),
            ],
            inboxConnected: true,
            pick: DesignShelf.pick(),
            sunrise: "6:02 AM", sunset: "8:09 PM",
            moonName: "Waning crescent",
            placeLabel: "Biloxi, Mississippi")
    }
}
