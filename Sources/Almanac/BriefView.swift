import SwiftUI

/// The panel edition, in Carbide: the same machined instrument-panel look
/// as Ticker and Pacer — each section is a TrackCard, IBM Plex Mono for
/// anything numeric or timed, Barlow Condensed for signage.
struct BriefView: View {
    @Bindable var engine: BriefEngine
    @State private var showSettings = false
    @State private var appeared = false

    var body: some View {
        VStack(spacing: 0) {
            CarbideScrollView {
                VStack(alignment: .leading, spacing: Theme.gap) {
                    header
                    if let brief = engine.brief {
                        if let alert = brief.alertHeadline { alertBand(alert) }
                        TrackCard(title: "This Morning") { leadBlock(brief) }.reveal(1)
                        if let w = brief.weather {
                            TrackCard(title: "Weather") { weatherBlock(w) }.reveal(2)
                        }
                        TrackCard(title: "The Day") { dayBlock(brief) }.reveal(3)
                        if !brief.tasks.isEmpty {
                            TrackCard(title: "Tasks") { tasksBlock(brief.tasks) }.reveal(4)
                        }
                        if let m = brief.miles {
                            TrackCard(title: "Miles") { milesBlock(m) }.reveal(5)
                        }
                        if let news = brief.news {
                            TrackCard(title: "News", accessory: news.onDevice ? "on-device" : nil) {
                                newsBlock(news)
                            }.reveal(6)
                        }
                        TrackCard(title: "Inbox") { inboxBlock(brief) }.reveal(7)
                        TrackCard(title: "Today's Study") { studyBlock(brief.pick) }.reveal(8)
                    } else {
                        emptyState
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 16)
                .padding(.bottom, 12)
            }
            footer
        }
        .frame(width: 384, height: 640)
        .background(Theme.asphalt)
        .preferredColorScheme(.dark)
        .sheet(isPresented: $showSettings) { SettingsView(engine: engine) }
        .onAppear {
            Theme.registerFonts()
            appeared = false
            withAnimation(.easeOut(duration: 0.5).delay(0.05)) { appeared = true }
        }
    }

    // MARK: Header

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        let name = NSFullUserName().components(separatedBy: " ").first?.lowercased() ?? "there"
        switch hour {
        case 4..<12: return "good morning, \(name)."
        case 12..<17: return "good afternoon, \(name)."
        default: return "good evening, \(name)."
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text("ALMANAC")
                    .font(Theme.display(22))
                    .tracking(2)
                    .foregroundStyle(Theme.chalk)
                Spacer()
                if let n = engine.brief?.edition {
                    Text("NO. \(n)")
                        .font(Theme.mono(10))
                        .foregroundStyle(Theme.chalkDim)
                }
            }
            Text(greeting)
                .font(Theme.body(15, weight: .medium))
                .foregroundStyle(Theme.chalk)
            HStack(spacing: 6) {
                Text(Date().formatted(.dateTime.weekday(.wide).month(.wide).day()).lowercased())
                    .font(Theme.mono(10.5))
                    .foregroundStyle(Theme.chalkDim)
                if let sr = engine.brief?.sunrise, let ss = engine.brief?.sunset {
                    Text("· sun \(sr.lowercased())–\(ss.lowercased()) · \(engine.brief?.moonName.lowercased() ?? "")")
                        .font(Theme.mono(10))
                        .foregroundStyle(Theme.chalkDim.opacity(0.8))
                }
            }
        }
        .reveal(0)
        .opacity(appeared ? 1 : 0)
    }

    private func alertBand(_ alert: String) -> some View {
        HStack(spacing: 8) {
            GlyphView(glyph: .bell, size: 12, color: Theme.asphalt)
            Text(alert.uppercased())
                .font(Theme.condensed(11))
                .tracking(1)
                .foregroundStyle(Theme.asphalt)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(Theme.track, in: RoundedRectangle(cornerRadius: 2, style: .continuous))
    }

    // MARK: Sections

    private func leadBlock(_ brief: Brief) -> some View {
        Text(brief.lead)
            .font(Theme.body(12))
            .lineSpacing(5)
            .foregroundStyle(Theme.chalk)
    }

    private func weatherBlock(_ w: WeatherBlock) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                StatBlock(value: "\(w.now)°", label: w.summary, size: 26)
                VStack(alignment: .trailing, spacing: 1) {
                    Text("H \(w.high)°")
                        .font(Theme.mono(11))
                        .foregroundStyle(Theme.chalkDim)
                    Text("L \(w.low)°")
                        .font(Theme.mono(11))
                        .foregroundStyle(Theme.chalkDim)
                }
            }
            if let rain = w.rainWindow {
                Text(rain.lowercased())
                    .font(Theme.body(11))
                    .foregroundStyle(Theme.chalkDim)
            }
        }
    }

    private func dayBlock(_ brief: Brief) -> some View {
        Group {
            if brief.events.isEmpty {
                Text("no appointments — the day is yours.")
                    .font(Theme.body(12))
                    .foregroundStyle(Theme.chalkDim)
            } else {
                VStack(alignment: .leading, spacing: 9) {
                    ForEach(brief.events) { e in
                        HStack(alignment: .firstTextBaseline, spacing: 10) {
                            Text(e.time.lowercased().replacingOccurrences(of: " ", with: ""))
                                .font(Theme.mono(11))
                                .foregroundStyle(Theme.chalk)
                                .frame(width: 58, alignment: .leading)
                            VStack(alignment: .leading, spacing: 1) {
                                Text(e.title)
                                    .font(Theme.body(12))
                                    .foregroundStyle(Theme.chalk)
                                if let loc = e.location {
                                    Text(loc.lowercased())
                                        .font(Theme.body(10))
                                        .foregroundStyle(Theme.chalkDim)
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    private func tasksBlock(_ tasks: [TaskLine]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(tasks) { t in
                HStack(alignment: .firstTextBaseline, spacing: 9) {
                    Circle()
                        .strokeBorder(Theme.chalk, lineWidth: 1.3)
                        .background(Circle().fill(t.overdue ? Theme.chalk : .clear).padding(3))
                        .frame(width: 11, height: 11)
                    Text(t.title)
                        .font(Theme.body(12))
                        .foregroundStyle(Theme.chalk)
                    Spacer(minLength: 0)
                    Text(t.overdue ? "OVERDUE" : (t.dueLabel?.lowercased() ?? ""))
                        .font(Theme.condensed(9.5))
                        .tracking(t.overdue ? 1 : 0)
                        .foregroundStyle(t.overdue ? Theme.track : Theme.chalkDim)
                }
            }
        }
    }

    private func milesBlock(_ m: MilesBlock) -> some View {
        let fraction = max(0, min(1, m.weekMiles / max(m.goal, 0.1)))
        return VStack(alignment: .leading, spacing: 7) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(m.weekMiles == m.weekMiles.rounded() ? "\(Int(m.weekMiles))" : String(format: "%.1f", m.weekMiles))
                    .font(Theme.stat(22))
                    .foregroundStyle(Theme.chalk)
                Text("/ \(Int(m.goal)) mi")
                    .font(Theme.mono(11))
                    .foregroundStyle(Theme.chalkDim)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Rectangle().fill(Theme.hairline)
                    Rectangle().fill(Theme.track)
                        .frame(width: appeared ? geo.size.width * fraction : 0)
                }
            }
            .frame(height: 4)
            .animation(.easeOut(duration: 0.8).delay(0.2), value: appeared)
            Text(m.note.lowercased())
                .font(Theme.body(10.5))
                .foregroundStyle(Theme.chalkDim)
            if let last = m.lastActivity {
                Text("last out: \(last.lowercased())")
                    .font(Theme.body(10))
                    .foregroundStyle(Theme.chalkDim.opacity(0.8))
            }
        }
    }

    private func newsBlock(_ news: NewsBlock) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(news.summary)
                .font(Theme.body(11.5))
                .lineSpacing(4)
                .foregroundStyle(Theme.chalk)
        }
    }

    private func inboxBlock(_ brief: Brief) -> some View {
        Group {
            if let error = brief.inboxError {
                Text("scan failed: \(error.lowercased())")
                    .font(Theme.body(11))
                    .foregroundStyle(Theme.chalkDim)
            } else if !brief.inboxConnected {
                Text("add your gmail app password in settings to flag mail that needs a reply.")
                    .font(Theme.body(11))
                    .foregroundStyle(Theme.chalkDim)
            } else if brief.inbox.isEmpty {
                Text("nothing waiting on a reply.")
                    .font(Theme.body(12))
                    .foregroundStyle(Theme.chalkDim)
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(brief.inbox) { m in
                        VStack(alignment: .leading, spacing: 1) {
                            HStack(spacing: 7) {
                                Text(m.fromName)
                                    .font(Theme.condensed(12))
                                    .foregroundStyle(Theme.chalk)
                                Text(m.ageLabel)
                                    .font(Theme.mono(9.5))
                                    .foregroundStyle(Theme.chalkDim)
                            }
                            Text(m.subject)
                                .font(Theme.body(11))
                                .foregroundStyle(Theme.chalkDim)
                                .lineLimit(1)
                        }
                    }
                }
            }
        }
    }

    private func studyBlock(_ pick: DesignPick) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(pick.category.uppercased())
                .font(Theme.condensed(9.5))
                .tracking(1)
                .foregroundStyle(Theme.chalkDim)
            Link(destination: URL(string: pick.url) ?? URL(string: "https://siteinspire.com")!) {
                Text(pick.title + "  →")
                    .font(Theme.condensed(13))
                    .tracking(0.5)
                    .foregroundStyle(Theme.chalk)
                    .underline()
            }
            Text(pick.blurb)
                .font(Theme.body(11))
                .lineSpacing(4)
                .foregroundStyle(Theme.chalkDim)
        }
    }

    private var emptyState: some View {
        VStack(spacing: 14) {
            Text(engine.generating ? "setting this morning's edition…" : "no edition yet today.")
                .font(Theme.body(12))
                .foregroundStyle(Theme.chalkDim)
            if !engine.generating {
                Button("SET TODAY'S EDITION") {
                    Task { await engine.generate(sendEmail: false) }
                }
                .buttonStyle(CarbideButton())
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 70)
    }

    // MARK: Footer

    private var footer: some View {
        HStack(spacing: 12) {
            Button {
                Task { await engine.generate(sendEmail: false) }
            } label: {
                GlyphView(glyph: .refresh, size: 12, color: Theme.chalkDim)
            }
            .buttonStyle(.plain)
            .help("refresh the edition")

            Text(engine.generating ? "gathering…" : (engine.sendStatus?.lowercased() ?? ""))
                .font(Theme.mono(10))
                .foregroundStyle(Theme.chalkDim)
                .lineLimit(1)
            Spacer()
            Button {
                showSettings = true
            } label: {
                GlyphView(glyph: .gear, size: 12, color: Theme.chalkDim)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 11)
        .background(Theme.asphalt)
        .overlay(alignment: .top) { Rectangle().fill(Theme.hairline).frame(height: 1) }
    }
}

struct CarbideButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Theme.condensed(10.5))
            .tracking(1.5)
            .foregroundStyle(configuration.isPressed ? Theme.chalkDim : Theme.asphalt)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(Rectangle().fill(Theme.track))
    }
}
