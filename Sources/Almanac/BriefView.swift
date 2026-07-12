import SwiftUI

/// The panel edition: black ink on white, monospaced like the wire
/// edition, sections split by hairlines, one custom glyph per section.
struct BriefView: View {
    @Bindable var engine: BriefEngine
    @State private var showSettings = false
    @State private var appeared = false

    var body: some View {
        VStack(spacing: 0) {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    header
                    if let brief = engine.brief {
                        if let alert = brief.alertHeadline { alertBand(alert) }
                        section(.sun, "THIS MORNING") { leadBlock(brief) }
                        if let w = brief.weather { section(.cloud, "WEATHER") { weatherBlock(w) } }
                        section(.calendar, "THE DAY") { dayBlock(brief) }
                        if !brief.tasks.isEmpty { section(.check, "TASKS") { tasksBlock(brief.tasks) } }
                        if let m = brief.miles { section(.route, "MILES") { milesBlock(m) } }
                        section(.mail, "INBOX") { inboxBlock(brief) }
                        section(.book, "TODAY'S STUDY") { studyBlock(brief.pick) }
                    } else {
                        emptyState
                    }
                }
                .padding(.horizontal, 24)
                .padding(.top, 22)
                .padding(.bottom, 12)
            }
            footer
        }
        .frame(width: 384, height: 640)
        .background(Mono.paper)
        .preferredColorScheme(.light)   // native controls stay ink-on-white
        .sheet(isPresented: $showSettings) { SettingsView(engine: engine) }
        .onAppear {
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
            HStack(spacing: 8) {
                GlyphView(glyph: .sun, size: 15)
                Text("ALMANAC")
                    .font(Mono.type(12, .bold))
                    .kerning(3.5)
                    .foregroundStyle(Mono.ink)
                Spacer()
                if let n = engine.brief?.edition {
                    Text("NO. \(n)")
                        .font(Mono.type(10))
                        .foregroundStyle(Mono.faint)
                }
            }
            Text(greeting)
                .font(Mono.type(17, .semibold))
                .foregroundStyle(Mono.ink)
            VStack(alignment: .leading, spacing: 2) {
                Text(Date().formatted(.dateTime.weekday(.wide).month(.wide).day()).lowercased())
                    .font(Mono.type(11))
                    .foregroundStyle(Mono.dim)
                if let sr = engine.brief?.sunrise, let ss = engine.brief?.sunset {
                    Text("sun \(sr.lowercased()) - \(ss.lowercased())  ·  \(engine.brief?.moonName.lowercased() ?? "")")
                        .font(Mono.type(10))
                        .foregroundStyle(Mono.faint)
                }
            }
        }
        .padding(.bottom, 16)
        .opacity(appeared ? 1 : 0)
    }

    // MARK: Section scaffold

    private func section(_ glyph: Glyph, _ label: String,
                         @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Rectangle().fill(Mono.rule).frame(height: 1)
            HStack(spacing: 7) {
                GlyphView(glyph: glyph, size: 12, color: Mono.ink)
                Text(label)
                    .font(Mono.type(10, .bold))
                    .kerning(2)
                    .foregroundStyle(Mono.ink)
            }
            .padding(.top, 4)
            content()
                .padding(.bottom, 14)
        }
        .opacity(appeared ? 1 : 0)
    }

    private func alertBand(_ alert: String) -> some View {
        HStack(spacing: 8) {
            GlyphView(glyph: .bell, size: 12, color: Mono.paper)
            Text(alert.uppercased())
                .font(Mono.type(10, .bold))
                .kerning(1)
                .foregroundStyle(Mono.paper)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(Mono.ink)
        .padding(.bottom, 14)
    }

    // MARK: Sections

    private func leadBlock(_ brief: Brief) -> some View {
        Text(brief.lead)
            .font(Mono.type(12))
            .lineSpacing(5)
            .foregroundStyle(Mono.ink)
    }

    private func weatherBlock(_ w: WeatherBlock) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text("\(w.now)°")
                    .font(Mono.type(30, .bold))
                    .foregroundStyle(Mono.ink)
                VStack(alignment: .leading, spacing: 1) {
                    Text(w.summary.lowercased())
                        .font(Mono.type(12))
                        .foregroundStyle(Mono.ink)
                    Text("high \(w.high)  low \(w.low)")
                        .font(Mono.type(10))
                        .foregroundStyle(Mono.dim)
                }
            }
            if let rain = w.rainWindow {
                Text("* \(rain.lowercased())")
                    .font(Mono.type(11))
                    .foregroundStyle(Mono.dim)
            }
        }
    }

    private func dayBlock(_ brief: Brief) -> some View {
        Group {
            if brief.events.isEmpty {
                Text("no appointments - the day is yours.")
                    .font(Mono.type(12))
                    .foregroundStyle(Mono.dim)
            } else {
                VStack(alignment: .leading, spacing: 9) {
                    ForEach(brief.events) { e in
                        HStack(alignment: .firstTextBaseline, spacing: 10) {
                            Text(e.time.lowercased().replacingOccurrences(of: " ", with: ""))
                                .font(Mono.type(11, .bold))
                                .foregroundStyle(Mono.ink)
                                .frame(width: 58, alignment: .leading)
                            VStack(alignment: .leading, spacing: 1) {
                                Text(e.title)
                                    .font(Mono.type(12))
                                    .foregroundStyle(Mono.ink)
                                if let loc = e.location {
                                    Text(loc.lowercased())
                                        .font(Mono.type(10))
                                        .foregroundStyle(Mono.faint)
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
                        .strokeBorder(Mono.ink, lineWidth: 1.3)
                        .background(Circle().fill(t.overdue ? Mono.ink : .clear).padding(3))
                        .frame(width: 11, height: 11)
                    Text(t.title)
                        .font(Mono.type(12))
                        .foregroundStyle(Mono.ink)
                    Spacer(minLength: 0)
                    Text(t.overdue ? "OVERDUE" : (t.dueLabel?.lowercased() ?? ""))
                        .font(Mono.type(9, t.overdue ? .bold : .regular))
                        .kerning(t.overdue ? 1 : 0)
                        .foregroundStyle(t.overdue ? Mono.ink : Mono.faint)
                }
            }
        }
    }

    private func milesBlock(_ m: MilesBlock) -> some View {
        let fraction = max(0, min(1, m.weekMiles / max(m.goal, 0.1)))
        return VStack(alignment: .leading, spacing: 7) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(m.weekMiles == m.weekMiles.rounded() ? "\(Int(m.weekMiles))" : String(format: "%.1f", m.weekMiles))
                    .font(Mono.type(22, .bold))
                    .foregroundStyle(Mono.ink)
                Text("/ \(Int(m.goal)) mi")
                    .font(Mono.type(11))
                    .foregroundStyle(Mono.dim)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Rectangle().fill(Mono.rule)
                    Rectangle().fill(Mono.ink)
                        .frame(width: appeared ? geo.size.width * fraction : 0)
                }
            }
            .frame(height: 5)
            .animation(.easeOut(duration: 0.8).delay(0.2), value: appeared)
            Text(m.note.lowercased())
                .font(Mono.type(10))
                .foregroundStyle(Mono.dim)
            if let last = m.lastActivity {
                Text("last out: \(last.lowercased())")
                    .font(Mono.type(10))
                    .foregroundStyle(Mono.faint)
            }
        }
    }

    private func inboxBlock(_ brief: Brief) -> some View {
        Group {
            if let error = brief.inboxError {
                Text("scan failed: \(error.lowercased())")
                    .font(Mono.type(11))
                    .foregroundStyle(Mono.ink)
            } else if !brief.inboxConnected {
                Text("add your gmail app password in settings to flag mail that needs a reply.")
                    .font(Mono.type(11))
                    .foregroundStyle(Mono.dim)
            } else if brief.inbox.isEmpty {
                Text("nothing waiting on a reply.")
                    .font(Mono.type(12))
                    .foregroundStyle(Mono.dim)
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(brief.inbox) { m in
                        VStack(alignment: .leading, spacing: 1) {
                            HStack(spacing: 7) {
                                Text(m.fromName)
                                    .font(Mono.type(11.5, .bold))
                                    .foregroundStyle(Mono.ink)
                                Text(m.ageLabel)
                                    .font(Mono.type(9.5))
                                    .foregroundStyle(Mono.faint)
                            }
                            Text(m.subject)
                                .font(Mono.type(11))
                                .foregroundStyle(Mono.dim)
                                .lineLimit(1)
                        }
                    }
                }
            }
        }
    }

    private func studyBlock(_ pick: DesignPick) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(pick.category.lowercased())
                .font(Mono.type(9.5))
                .kerning(1)
                .foregroundStyle(Mono.faint)
            Link(destination: URL(string: pick.url) ?? URL(string: "https://siteinspire.com")!) {
                Text(pick.title + "  ->")
                    .font(Mono.type(13, .bold))
                    .foregroundStyle(Mono.ink)
                    .underline()
            }
            Text(pick.blurb)
                .font(Mono.type(11))
                .lineSpacing(4)
                .foregroundStyle(Mono.dim)
        }
        .padding(12)
        .overlay(Rectangle().strokeBorder(Mono.ink, lineWidth: 1.2))
    }

    private var emptyState: some View {
        VStack(spacing: 14) {
            Text(engine.generating ? "setting this morning's edition..." : "no edition yet today.")
                .font(Mono.type(12))
                .foregroundStyle(Mono.dim)
            if !engine.generating {
                Button("SET TODAY'S EDITION") {
                    Task { await engine.generate(sendEmail: false) }
                }
                .buttonStyle(InkButton())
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
                GlyphView(glyph: .refresh, size: 12, color: Mono.dim)
            }
            .buttonStyle(.plain)
            .help("refresh the edition")

            Text(engine.generating ? "gathering..." : (engine.sendStatus?.lowercased() ?? ""))
                .font(Mono.type(10))
                .foregroundStyle(Mono.faint)
                .lineLimit(1)
            Spacer()
            Button {
                showSettings = true
            } label: {
                GlyphView(glyph: .gear, size: 12, color: Mono.dim)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 11)
        .background(Mono.paper)
        .overlay(alignment: .top) { Rectangle().fill(Mono.rule).frame(height: 1) }
    }
}

struct InkButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Mono.type(10.5, .bold))
            .kerning(1.5)
            .foregroundStyle(configuration.isPressed ? Mono.dim : Mono.paper)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(Rectangle().fill(Mono.ink))
    }
}
