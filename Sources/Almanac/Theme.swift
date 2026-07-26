import SwiftUI
import CoreText

/// "Carbide" — a machined, monochrome instrument panel.
/// Ported verbatim from Ticker/Pacer: carbon blacks stacked by elevation, a
/// single pure-white accent, graded steel greys, no hue anywhere. Barlow
/// Condensed for signage, IBM Plex Mono for anything numeric, SF Pro for
/// body copy. Kept in sync with Ticker/Pacer's Theme.swift so all three
/// apps read as one family.
enum Theme {
    static let asphalt   = Color(red: 0.039, green: 0.039, blue: 0.043)  // #0A0A0B window bg
    static let sublayer  = Color(red: 0.071, green: 0.071, blue: 0.078)  // #121214 cards
    static let lane      = Color(red: 0.106, green: 0.106, blue: 0.114)  // #1B1B1D raised card / hover
    static let track     = Color(red: 0.949, green: 0.949, blue: 0.957)  // #F2F2F4 the one accent: white
    static let trackDeep = Color(red: 0.545, green: 0.545, blue: 0.573)  // #8B8B92 accent shadow / steel
    static let chalk     = Color(red: 0.878, green: 0.878, blue: 0.890)  // #E0E0E3 primary text
    static let chalkDim  = Color(red: 0.463, green: 0.463, blue: 0.494)  // #76767E secondary text
    static let gold      = Color(red: 1.000, green: 1.000, blue: 1.000)  // #FFFFFF peaks — the only pure white
    static let infield   = Color(red: 0.729, green: 0.729, blue: 0.749)  // #BABABF positive deltas

    static let hairline = chalk.opacity(0.10)
    static let gap: CGFloat = 12

    // MARK: - Bundled fonts

    static func registerFonts() {
        let dirs = [
            Bundle.main.resourceURL?.appendingPathComponent("Fonts"),
            URL(fileURLWithPath: FileManager.default.currentDirectoryPath).appendingPathComponent("Resources/Fonts"),
        ]
        for dir in dirs.compactMap({ $0 }) {
            guard let files = try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil) else { continue }
            for f in files where f.pathExtension == "ttf" {
                CTFontManagerRegisterFontsForURL(f as CFURL, .process, nil)
            }
            if !files.isEmpty { break }
        }
    }

    // Type roles
    static func display(_ size: CGFloat) -> Font {
        .custom("BarlowCondensed-Bold", size: size)
    }
    static func condensed(_ size: CGFloat) -> Font {
        .custom("BarlowCondensed-SemiBold", size: size)
    }
    static func condensedMedium(_ size: CGFloat) -> Font {
        .custom("BarlowCondensed-Medium", size: size)
    }
    static func stat(_ size: CGFloat) -> Font {
        .custom("IBMPlexMono-SemiBold", size: size)
    }
    static func mono(_ size: CGFloat) -> Font {
        .custom("IBMPlexMono-Medium", size: size)
    }
    static func body(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight)
    }
}

// MARK: - Motion

/// Staggered reveal: cards rise and fade in, one after another.
struct Reveal: ViewModifier {
    var order: Int
    @State private var shown = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .opacity(shown ? 1 : 0)
            .offset(y: shown || reduceMotion ? 0 : 8)
            .onAppear {
                guard !shown else { return }
                if reduceMotion {
                    shown = true
                } else {
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.9)
                        .delay(Double(order) * 0.035)) { shown = true }
                }
            }
    }
}

/// Hover lift for cards: hairline brightens, card rises a touch.
struct HoverLift: ViewModifier {
    @State private var hovering = false
    func body(content: Content) -> some View {
        content
            .shadow(color: .black.opacity(hovering ? 0.3 : 0), radius: 12, y: 5)
            .animation(.easeOut(duration: 0.15), value: hovering)
            .onHover { hovering = $0 }
    }
}

/// Press feedback for tappable cards.
struct CardPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.975 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

extension View {
    func reveal(_ order: Int) -> some View { modifier(Reveal(order: order)) }
    func hoverLift() -> some View { modifier(HoverLift()) }
}

// MARK: - Carbide scroll indicator

private struct ScrollMetrics: Equatable {
    var frac: CGFloat
    var thumbFraction: CGFloat

    init(_ geo: ScrollGeometry, axis: Axis.Set) {
        let visible = axis == .vertical ? geo.containerSize.height : geo.containerSize.width
        let total = max(axis == .vertical ? geo.contentSize.height : geo.contentSize.width, visible)
        thumbFraction = total > 0 ? min(1, visible / total) : 1
        let maxOffset = max(0, total - visible)
        let offset = axis == .vertical ? geo.contentOffset.y : geo.contentOffset.x
        frac = maxOffset > 0 ? min(1, max(0, offset / maxOffset)) : 0
    }

    static let zero = ScrollMetrics(frac: 0, thumbFraction: 1)
    init(frac: CGFloat, thumbFraction: CGFloat) {
        self.frac = frac
        self.thumbFraction = thumbFraction
    }
}

private struct HideNativeScroller: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView {
        let v = NSView()
        DispatchQueue.main.async { configure(v) }
        return v
    }
    func updateNSView(_ nsView: NSView, context: Context) {
        DispatchQueue.main.async { configure(nsView) }
    }
    private func configure(_ view: NSView) {
        guard let scrollView = view.enclosingScrollView else { return }
        scrollView.hasVerticalScroller = false
        scrollView.hasHorizontalScroller = false
        scrollView.autohidesScrollers = true
    }
}

private struct ScrollMetricsBox: Equatable {
    var value: ScrollMetrics
    init(_ value: ScrollMetrics) { self.value = value }
}

/// Drop-in replacement for `ScrollView` with a thin Carbide capsule scrollbar.
struct CarbideScrollView<Content: View>: View {
    var axis: Axis.Set = .vertical
    @ViewBuilder var content: Content

    @State private var metrics = ScrollMetrics.zero
    @State private var visible = false
    @State private var hideTask: DispatchWorkItem?

    var body: some View {
        ScrollView(axis) {
            content.background(HideNativeScroller())
        }
        .scrollIndicators(.hidden)
        .onScrollGeometryChange(for: ScrollMetricsBox.self) { ScrollMetricsBox(ScrollMetrics($0, axis: axis)) } action: { _, new in
            metrics = new.value
            visible = true
            hideTask?.cancel()
            let task = DispatchWorkItem { withAnimation(.easeOut(duration: 0.3)) { visible = false } }
            hideTask = task
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.7, execute: task)
        }
        .overlay(alignment: axis == .vertical ? .trailing : .bottom) {
            GeometryReader { g in
                let trackLength = axis == .vertical ? g.size.height : g.size.width
                let thumbLength = max(28, trackLength * metrics.thumbFraction)
                let offset = (trackLength - thumbLength) * metrics.frac
                Capsule()
                    .fill(Theme.chalk.opacity(0.4))
                    .frame(width: axis == .vertical ? 3 : thumbLength,
                           height: axis == .vertical ? thumbLength : 3)
                    .offset(x: axis == .vertical ? 0 : offset,
                            y: axis == .vertical ? offset : 0)
            }
            .frame(width: axis == .vertical ? 3 : nil, height: axis == .horizontal ? 3 : nil)
            .padding(axis == .vertical ? .trailing : .bottom, 2)
            .opacity(visible ? 1 : 0)
            .allowsHitTesting(false)
        }
    }
}

// MARK: - Shared components

/// Card with the track's lane-line top rule.
struct TrackCard<Content: View, Trailing: View>: View {
    var title: String? = nil
    var accessory: String? = nil
    @ViewBuilder var content: Content
    @ViewBuilder var trailing: Trailing

    init(title: String? = nil, accessory: String? = nil,
         @ViewBuilder content: () -> Content, @ViewBuilder trailing: () -> Trailing) {
        self.title = title
        self.accessory = accessory
        self.content = content()
        self.trailing = trailing()
    }

    init(title: String? = nil, accessory: String? = nil,
         @ViewBuilder content: () -> Content) where Trailing == EmptyView {
        self.title = title
        self.accessory = accessory
        self.content = content()
        self.trailing = EmptyView()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let title {
                HStack(alignment: .firstTextBaseline) {
                    Text(title.uppercased())
                        .font(Theme.condensed(15))
                        .tracking(2.4)
                        .foregroundStyle(Theme.chalkDim)
                    Spacer()
                    if let accessory {
                        Text(accessory)
                            .font(Theme.mono(10.5))
                            .foregroundStyle(Theme.chalkDim)
                    }
                    trailing
                }
                Rectangle().fill(Theme.hairline).frame(height: 1)
            }
            content
        }
        .padding(16)
        .background(Theme.sublayer, in: RoundedRectangle(cornerRadius: 2, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 2, style: .continuous)
                .strokeBorder(Theme.chalk.opacity(0.11), lineWidth: 1)
        )
        .overlay(CornerBrackets())
    }
}

/// Mil-spec corner ticks — four short L brackets, the single detail that
/// carries the rugged look, applied to every card via TrackCard.
struct CornerBrackets: View {
    var length: CGFloat = 9
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height, l = length
            Path { p in
                p.move(to: .init(x: 0, y: l)); p.addLine(to: .init(x: 0, y: 0)); p.addLine(to: .init(x: l, y: 0))
                p.move(to: .init(x: w - l, y: 0)); p.addLine(to: .init(x: w, y: 0)); p.addLine(to: .init(x: w, y: l))
                p.move(to: .init(x: w, y: h - l)); p.addLine(to: .init(x: w, y: h)); p.addLine(to: .init(x: w - l, y: h))
                p.move(to: .init(x: l, y: h)); p.addLine(to: .init(x: 0, y: h)); p.addLine(to: .init(x: 0, y: h - l))
            }
            .stroke(Theme.chalk.opacity(0.35), lineWidth: 1.5)
        }
        .allowsHitTesting(false)
    }
}

/// Big number + small label, the scoreboard idiom.
struct StatBlock: View {
    var value: String
    var label: String
    var sub: String? = nil
    var color: Color = Theme.chalk
    var size: CGFloat = 24

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(Theme.stat(size))
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(label.uppercased())
                .font(Theme.condensed(12))
                .tracking(1.8)
                .foregroundStyle(Theme.chalkDim)
            if let sub {
                Text(sub)
                    .font(Theme.body(11))
                    .foregroundStyle(Theme.chalkDim.opacity(0.8))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

extension View {
    /// Standard page scaffold: title row styled like a stamped panel label.
    func almanacPage(title: String, subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text(title.uppercased())
                    .font(Theme.display(22))
                    .foregroundStyle(Theme.chalk)
                    .tracking(2)
                Text("/ " + subtitle.uppercased())
                    .font(Theme.mono(10))
                    .tracking(1.5)
                    .foregroundStyle(Theme.chalkDim)
                    .lineLimit(1)
            }
            .reveal(0)
            self
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(16)
    }
}
