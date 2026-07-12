import SwiftUI

/// The panel edition: same almanac page as the email, rendered native,
/// with a sunrise that actually rises when you open it.
struct BriefView: View {
    @Bindable var engine: BriefEngine
    @State private var showSettings = false
    @State private var appeared = false

    var body: some View {
        VStack(spacing: 0) {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    masthead
                    if let brief = engine.brief {
                        if let alert = brief.alertHeadline { alertBand(alert) }
                        leadBlock(brief)
                        if let w = brief.weather { weatherBlock(w) }
                        dayBlock(brief)
                        if !brief.tasks.isEmpty { tasksBlock(brief.tasks) }
                        if let m = brief.miles { milesBlock(m) }
                        inboxBlock(brief)
                        studyBlock(brief.pick)
                    } else {
                        emptyState
                    }
                }
                .padding(26)
            }
            footer
        }
        .frame(width: 384, height: 620)
        .background(Tidewater.paper)
        .sheet(isPresented: $showSettings) { SettingsView(engine: engine) }
        .onAppear {
            appeared = false
            withAnimation(.easeOut(duration: 1.4).delay(0.15)) { appeared = true }
        }
    }

    // MARK: Masthead with rising sun

    private var masthead: some View {
        VStack(spacing: 3) {
            SunriseMark(risen: appeared)
                .frame(width: 44, height: 26)
                .padding(.bottom, 6)
            Text("ALMANAC")
                .font(Tidewater.serif(24, .bold))
                .kerning(9)
                .foregroundStyle(Tidewater.ink)
                .padding(.leading, 9)   // optically recenter the kerned caps
            Text(Date().formatted(.dateTime.weekday(.wide).month(.wide).day()).uppercased())
                .font(Tidewater.label(10))
                .kerning(1.8)
                .foregroundStyle(Tidewater.inkSoft)
            HStack(spacing: 6) {
                if let sr = engine.brief?.sunrise { Text("☼ \(sr.lowercased())") }
                if let ss = engine.brief?.sunset { Text("· \(ss.lowercased())") }
                if let moon = engine.brief?.moonName { Text("· \(moon)") }
            }
            .font(Tidewater.serif(11).italic())
            .foregroundStyle(Tidewater.haze)

            DoubleRule().padding(.top, 12)
        }
        .frame(maxWidth: .infinity)
        .padding(.bottom, 18)
    }

    // MARK: Sections

    private func sectionHeader(_ text: String) -> some View {
        SectionLabel(text: text).padding(.bottom, 8)
    }

    private func alertBand(_ alert: String) -> some View {
        Text("⚠ \(alert.uppercased())")
            .font(Tidewater.label(10))
            .kerning(1.2)
            .foregroundStyle(Tidewater.paper)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .background(Tidewater.clay)
            .padding(.bottom, 16)
    }

    private func leadBlock(_ brief: Brief) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            sectionHeader("The Morning Line")
            Text(brief.lead)
                .font(Tidewater.serif(14))
                .lineSpacing(5)
                .foregroundStyle(Tidewater.ink)
            SectionDivider()
        }
    }

    private func weatherBlock(_ w: WeatherBlock) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            sectionHeader("The Weather")
            HStack(alignment: .top, spacing: 14) {
                Text("\(w.now)°")
                    .font(Tidewater.figures(38, .medium))
                    .foregroundStyle(Tidewater.ink)
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Image(systemName: w.symbol).font(.system(size: 13))
                        Text(w.summary).font(Tidewater.serif(14))
                    }
                    .foregroundStyle(Tidewater.ink)
                    Text("High \(w.high)°  /  Low \(w.low)°")
                        .font(Tidewater.figures(12, .regular))
                        .foregroundStyle(Tidewater.inkSoft)
                }
                .padding(.top, 5)
                Spacer()
            }
            if let rain = w.rainWindow {
                Text(rain)
                    .font(Tidewater.serif(12).italic())
                    .foregroundStyle(Tidewater.inkSoft)
                    .padding(.top, 4)
            }
            SectionDivider()
        }
    }

    private func dayBlock(_ brief: Brief) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            sectionHeader("The Day")
            if brief.events.isEmpty {
                Text("No appointments — the day is yours.")
                    .font(Tidewater.serif(13).italic())
                    .foregroundStyle(Tidewater.haze)
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(brief.events) { e in
                        HStack(alignment: .firstTextBaseline, spacing: 10) {
                            Text(e.time.lowercased())
                                .font(Tidewater.figures(11, .semibold))
                                .foregroundStyle(Tidewater.brass)
                                .frame(width: 62, alignment: .leading)
                            VStack(alignment: .leading, spacing: 1) {
                                Text(e.title)
                                    .font(Tidewater.serif(13.5))
                                    .foregroundStyle(Tidewater.ink)
                                if let loc = e.location {
                                    Text(loc).font(Tidewater.serif(11)).foregroundStyle(Tidewater.haze)
                                }
                            }
                        }
                    }
                }
            }
            SectionDivider()
        }
    }

    private func tasksBlock(_ tasks: [TaskLine]) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            sectionHeader("Tasks")
            VStack(alignment: .leading, spacing: 7) {
                ForEach(tasks) { t in
                    HStack(alignment: .firstTextBaseline, spacing: 9) {
                        Rectangle()
                            .strokeBorder(t.overdue ? Tidewater.clay : Tidewater.haze, lineWidth: 1.4)
                            .frame(width: 9, height: 9)
                        Text(t.title)
                            .font(Tidewater.serif(13.5))
                            .foregroundStyle(Tidewater.ink)
                        if t.overdue {
                            Text("OVERDUE")
                                .font(Tidewater.label(8.5))
                                .kerning(1)
                                .foregroundStyle(Tidewater.clay)
                        } else if let due = t.dueLabel {
                            Text(due).font(Tidewater.serif(11)).foregroundStyle(Tidewater.haze)
                        }
                    }
                }
            }
            SectionDivider()
        }
    }

    private func milesBlock(_ m: MilesBlock) -> some View {
        let fraction = max(0, min(1, m.weekMiles / max(m.goal, 0.1)))
        return VStack(alignment: .leading, spacing: 0) {
            sectionHeader("The Week's Miles")
            HStack(alignment: .firstTextBaseline, spacing: 5) {
                Text(m.weekMiles == m.weekMiles.rounded() ? "\(Int(m.weekMiles))" : String(format: "%.1f", m.weekMiles))
                    .font(Tidewater.figures(20, .bold))
                    .foregroundStyle(Tidewater.ink)
                Text("of \(Int(m.goal)) miles")
                    .font(Tidewater.serif(12))
                    .foregroundStyle(Tidewater.inkSoft)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Rectangle().fill(Color(hex: 0xE4DBC6))
                    Rectangle().fill(Tidewater.tidepool)
                        .frame(width: appeared ? geo.size.width * fraction : 0)
                }
            }
            .frame(height: 7)
            .padding(.vertical, 7)
            .animation(.easeOut(duration: 1.1).delay(0.3), value: appeared)
            Text(m.note)
                .font(Tidewater.serif(12).italic())
                .foregroundStyle(Tidewater.inkSoft)
            if let last = m.lastActivity {
                Text("Last out: \(last)")
                    .font(Tidewater.serif(11))
                    .foregroundStyle(Tidewater.haze)
                    .padding(.top, 2)
            }
            SectionDivider()
        }
    }

    private func inboxBlock(_ brief: Brief) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            sectionHeader("The Inbox")
            if !brief.inboxConnected {
                Text("Gmail isn't connected — add an app password in Settings and the morning brief will flag the messages that need you.")
                    .font(Tidewater.serif(12).italic())
                    .foregroundStyle(Tidewater.haze)
            } else if brief.inbox.isEmpty {
                Text("Nothing waiting on a reply. A clean slate.")
                    .font(Tidewater.serif(13).italic())
                    .foregroundStyle(Tidewater.haze)
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(brief.inbox) { m in
                        VStack(alignment: .leading, spacing: 1) {
                            HStack(spacing: 6) {
                                Text(m.fromName).font(Tidewater.serif(13, .bold))
                                    .foregroundStyle(Tidewater.ink)
                                Text(m.ageLabel).font(Tidewater.serif(11))
                                    .foregroundStyle(Tidewater.haze)
                            }
                            Text(m.subject).font(Tidewater.serif(12.5))
                                .foregroundStyle(Tidewater.inkSoft)
                                .lineLimit(1)
                        }
                    }
                }
            }
            SectionDivider()
        }
    }

    private func studyBlock(_ pick: DesignPick) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            sectionHeader("Today's Study")
            VStack(alignment: .leading, spacing: 4) {
                Text(pick.category.uppercased())
                    .font(Tidewater.label(9))
                    .kerning(1.6)
                    .foregroundStyle(Tidewater.brass)
                Link(destination: URL(string: pick.url) ?? URL(string: "https://siteinspire.com")!) {
                    Text(pick.title)
                        .font(Tidewater.serif(15, .bold))
                        .foregroundStyle(Tidewater.ink)
                        .underline(color: Tidewater.brassPale)
                }
                Text(pick.blurb)
                    .font(Tidewater.serif(12))
                    .lineSpacing(3)
                    .foregroundStyle(Tidewater.inkSoft)
            }
            .padding(14)
            .overlay(Rectangle().strokeBorder(Tidewater.brass, lineWidth: 1))
        }
    }

    private var emptyState: some View {
        VStack(spacing: 10) {
            Text(engine.generating ? "Setting this morning's edition…" : "No edition yet today.")
                .font(Tidewater.serif(14).italic())
                .foregroundStyle(Tidewater.haze)
            if !engine.generating {
                Button("Set today's edition") {
                    Task { await engine.generate(sendEmail: false) }
                }
                .buttonStyle(BrassButton())
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 60)
    }

    // MARK: Footer

    private var footer: some View {
        HStack(spacing: 10) {
            Button {
                Task { await engine.generate(sendEmail: false) }
            } label: {
                Image(systemName: "arrow.clockwise").font(.system(size: 11, weight: .medium))
            }
            .buttonStyle(.plain)
            .foregroundStyle(Tidewater.inkSoft)
            .help("Refresh the edition")

            if engine.generating {
                Text("Gathering…").font(Tidewater.serif(11).italic()).foregroundStyle(Tidewater.haze)
            } else if let status = engine.sendStatus {
                Text(status).font(Tidewater.serif(11).italic()).foregroundStyle(Tidewater.haze)
            }
            Spacer()
            Button {
                showSettings = true
            } label: {
                Image(systemName: "gearshape").font(.system(size: 11, weight: .medium))
            }
            .buttonStyle(.plain)
            .foregroundStyle(Tidewater.inkSoft)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Tidewater.paperDeep)
        .overlay(alignment: .top) { Rule() }
    }
}

// MARK: - Ornaments

/// The brass sun coming up over the tide line — Almanac's mark.
struct SunriseMark: View {
    var risen: Bool
    var body: some View {
        ZStack(alignment: .bottom) {
            Circle()
                .fill(LinearGradient(colors: [Tidewater.brassPale, Tidewater.brass],
                                     startPoint: .top, endPoint: .bottom))
                .frame(width: 18, height: 18)
                .offset(y: risen ? -3 : 12)
                .clipShape(Rectangle().offset(y: -1))
            Rectangle().fill(Tidewater.ink).frame(height: 1.6)
        }
        .animation(.easeOut(duration: 1.4), value: risen)
    }
}

struct DoubleRule: View {
    var body: some View {
        VStack(spacing: 2) {
            Rectangle().fill(Tidewater.ink).frame(height: 2)
            Rectangle().fill(Tidewater.rule).frame(height: 1)
        }
    }
}

struct SectionDivider: View {
    var body: some View {
        Rule().padding(.vertical, 15)
    }
}

struct BrassButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Tidewater.serif(12, .semibold))
            .foregroundStyle(Tidewater.paper)
            .padding(.horizontal, 14)
            .padding(.vertical, 7)
            .background(configuration.isPressed ? Tidewater.brass.opacity(0.8) : Tidewater.brass)
    }
}
