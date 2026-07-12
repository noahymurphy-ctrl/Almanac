import SwiftUI

/// The panel edition, after stoic: near-black calm, warm serif, lowercase
/// voice, one quiet card per section, everything arriving in a slow breath.
struct BriefView: View {
    @Bindable var engine: BriefEngine
    @State private var showSettings = false
    @State private var appeared = false

    var body: some View {
        VStack(spacing: 0) {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 12) {
                    header
                    if let brief = engine.brief {
                        if let alert = brief.alertHeadline {
                            card(delay: 0.05) { alertBlock(alert) }
                        }
                        card(delay: 0.10) { leadBlock(brief) }
                        if let w = brief.weather { card(delay: 0.16) { weatherBlock(w, brief: brief) } }
                        card(delay: 0.22) { dayBlock(brief) }
                        if !brief.tasks.isEmpty { card(delay: 0.28) { tasksBlock(brief.tasks) } }
                        if let m = brief.miles { card(delay: 0.34) { milesBlock(m) } }
                        card(delay: 0.40) { inboxBlock(brief) }
                        card(delay: 0.46) { studyBlock(brief.pick) }
                    } else {
                        emptyState
                    }
                }
                .padding(20)
                .padding(.top, 6)
            }
            footer
        }
        .frame(width: 384, height: 640)
        .background(Midnight.void)
        .preferredColorScheme(.dark)   // native controls always legible
        .sheet(isPresented: $showSettings) { SettingsView(engine: engine) }
        .onAppear {
            appeared = false
            withAnimation(.easeOut(duration: 0.9).delay(0.05)) { appeared = true }
        }
    }

    // MARK: Header — the greeting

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
        VStack(alignment: .leading, spacing: 6) {
            MidnightSun(risen: appeared)
                .frame(width: 30, height: 20)
                .padding(.bottom, 8)
            Text(greeting)
                .font(.system(size: 27, weight: .light, design: .serif))
                .foregroundStyle(Midnight.text)
            HStack(spacing: 6) {
                Text(Date().formatted(.dateTime.weekday(.wide).month(.wide).day()).lowercased())
                if let n = engine.brief?.edition { Text("· no. \(n)") }
            }
            .font(.system(size: 12, design: .serif))
            .foregroundStyle(Midnight.faint)
            if let sr = engine.brief?.sunrise, let ss = engine.brief?.sunset {
                Text("first light \(sr.lowercased()) · last \(ss.lowercased()) · \(engine.brief?.moonName.lowercased() ?? "")")
                    .font(.system(size: 11, design: .serif).italic())
                    .foregroundStyle(Midnight.faint)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 4)
        .padding(.bottom, 6)
        .opacity(appeared ? 1 : 0)
    }

    // MARK: Card scaffold

    private func card(delay: Double, @ViewBuilder content: () -> some View) -> some View {
        content()
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(18)
            .background(Midnight.card)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(Midnight.cardEdge, lineWidth: 1)
            )
            .opacity(appeared ? 1 : 0)
            .offset(y: appeared ? 0 : 14)
            .animation(.easeOut(duration: 0.7).delay(delay), value: appeared)
    }

    private func whisper(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 11, design: .serif))
            .foregroundStyle(Midnight.faint)
            .padding(.bottom, 8)
    }

    // MARK: Sections

    private func alertBlock(_ alert: String) -> some View {
        HStack(spacing: 10) {
            Circle().fill(Midnight.clay).frame(width: 6, height: 6)
            Text(alert.lowercased())
                .font(.system(size: 14, design: .serif))
                .foregroundStyle(Midnight.clay)
        }
    }

    private func leadBlock(_ brief: Brief) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            whisper("this morning")
            Text(brief.lead)
                .font(.system(size: 15, weight: .light, design: .serif))
                .lineSpacing(6)
                .foregroundStyle(Midnight.text)
        }
    }

    private func weatherBlock(_ w: WeatherBlock, brief: Brief) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            whisper("the weather")
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Text("\(w.now)°")
                    .font(.system(size: 40, weight: .ultraLight, design: .serif))
                    .foregroundStyle(Midnight.text)
                VStack(alignment: .leading, spacing: 2) {
                    Text(w.summary.lowercased())
                        .font(.system(size: 14, design: .serif))
                        .foregroundStyle(Midnight.dim)
                    Text("high \(w.high)° · low \(w.low)°")
                        .font(.system(size: 12, design: .serif).monospacedDigit())
                        .foregroundStyle(Midnight.faint)
                }
            }
            if let rain = w.rainWindow {
                Text(rain.lowercased())
                    .font(.system(size: 12, design: .serif).italic())
                    .foregroundStyle(Midnight.sand)
                    .padding(.top, 6)
            }
        }
    }

    private func dayBlock(_ brief: Brief) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            whisper("the day")
            if brief.events.isEmpty {
                Text("no appointments — the day is yours.")
                    .font(.system(size: 14, weight: .light, design: .serif).italic())
                    .foregroundStyle(Midnight.dim)
            } else {
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(brief.events) { e in
                        HStack(alignment: .firstTextBaseline, spacing: 12) {
                            Text(e.time.lowercased())
                                .font(.system(size: 12, design: .serif).monospacedDigit())
                                .foregroundStyle(Midnight.sand)
                                .frame(width: 60, alignment: .leading)
                            VStack(alignment: .leading, spacing: 1) {
                                Text(e.title)
                                    .font(.system(size: 14, design: .serif))
                                    .foregroundStyle(Midnight.text)
                                if let loc = e.location {
                                    Text(loc.lowercased())
                                        .font(.system(size: 11, design: .serif))
                                        .foregroundStyle(Midnight.faint)
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    private func tasksBlock(_ tasks: [TaskLine]) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            whisper("tasks")
            VStack(alignment: .leading, spacing: 9) {
                ForEach(tasks) { t in
                    HStack(alignment: .firstTextBaseline, spacing: 11) {
                        Circle()
                            .strokeBorder(t.overdue ? Midnight.clay : Midnight.faint, lineWidth: 1.2)
                            .frame(width: 10, height: 10)
                        Text(t.title)
                            .font(.system(size: 14, design: .serif))
                            .foregroundStyle(Midnight.text)
                        Spacer(minLength: 0)
                        if t.overdue {
                            Text("overdue")
                                .font(.system(size: 11, design: .serif).italic())
                                .foregroundStyle(Midnight.clay)
                        } else if let due = t.dueLabel {
                            Text(due.lowercased())
                                .font(.system(size: 11, design: .serif))
                                .foregroundStyle(Midnight.faint)
                        }
                    }
                }
            }
        }
    }

    private func milesBlock(_ m: MilesBlock) -> some View {
        let fraction = max(0, min(1, m.weekMiles / max(m.goal, 0.1)))
        return VStack(alignment: .leading, spacing: 0) {
            whisper("the week's miles")
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(m.weekMiles == m.weekMiles.rounded() ? "\(Int(m.weekMiles))" : String(format: "%.1f", m.weekMiles))
                    .font(.system(size: 26, weight: .light, design: .serif).monospacedDigit())
                    .foregroundStyle(Midnight.text)
                Text("of \(Int(m.goal))")
                    .font(.system(size: 13, design: .serif))
                    .foregroundStyle(Midnight.dim)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Midnight.cardEdge)
                    Capsule().fill(Midnight.sage)
                        .frame(width: appeared ? geo.size.width * fraction : 0)
                }
            }
            .frame(height: 3)
            .padding(.vertical, 10)
            .animation(.easeOut(duration: 1.2).delay(0.5), value: appeared)
            Text(m.note.lowercased())
                .font(.system(size: 12, design: .serif).italic())
                .foregroundStyle(Midnight.dim)
            if let last = m.lastActivity {
                Text("last out: \(last.lowercased())")
                    .font(.system(size: 11, design: .serif))
                    .foregroundStyle(Midnight.faint)
                    .padding(.top, 2)
            }
        }
    }

    private func inboxBlock(_ brief: Brief) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            whisper("the inbox")
            if !brief.inboxConnected {
                Text("connect gmail in settings and mornings will flag the mail that needs you.")
                    .font(.system(size: 13, weight: .light, design: .serif).italic())
                    .foregroundStyle(Midnight.dim)
            } else if brief.inbox.isEmpty {
                Text("nothing waiting on a reply. a clean slate.")
                    .font(.system(size: 14, weight: .light, design: .serif).italic())
                    .foregroundStyle(Midnight.dim)
            } else {
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(brief.inbox) { m in
                        VStack(alignment: .leading, spacing: 1) {
                            HStack(spacing: 8) {
                                Text(m.fromName)
                                    .font(.system(size: 13.5, design: .serif))
                                    .foregroundStyle(Midnight.text)
                                Text(m.ageLabel)
                                    .font(.system(size: 11, design: .serif))
                                    .foregroundStyle(Midnight.faint)
                            }
                            Text(m.subject)
                                .font(.system(size: 12.5, weight: .light, design: .serif))
                                .foregroundStyle(Midnight.dim)
                                .lineLimit(1)
                        }
                    }
                }
            }
        }
    }

    private func studyBlock(_ pick: DesignPick) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            whisper("today's study — \(pick.category.lowercased())")
            Link(destination: URL(string: pick.url) ?? URL(string: "https://siteinspire.com")!) {
                Text(pick.title)
                    .font(.system(size: 16, weight: .regular, design: .serif))
                    .foregroundStyle(Midnight.sand)
                    .underline(color: Midnight.sand.opacity(0.35))
            }
            Text(pick.blurb)
                .font(.system(size: 12.5, weight: .light, design: .serif))
                .lineSpacing(4)
                .foregroundStyle(Midnight.dim)
        }
    }

    private var emptyState: some View {
        VStack(spacing: 14) {
            Text(engine.generating ? "setting this morning's edition…" : "no edition yet today.")
                .font(.system(size: 14, weight: .light, design: .serif).italic())
                .foregroundStyle(Midnight.dim)
            if !engine.generating {
                Button("set today's edition") {
                    Task { await engine.generate(sendEmail: false) }
                }
                .buttonStyle(SandButton())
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
                Image(systemName: "arrow.clockwise").font(.system(size: 11, weight: .light))
            }
            .buttonStyle(.plain)
            .foregroundStyle(Midnight.faint)
            .help("refresh the edition")

            Text(engine.generating ? "gathering…" : (engine.sendStatus?.lowercased() ?? ""))
                .font(.system(size: 11, design: .serif).italic())
                .foregroundStyle(Midnight.faint)
                .lineLimit(1)
            Spacer()
            Button {
                showSettings = true
            } label: {
                Image(systemName: "circle.grid.2x1").font(.system(size: 11, weight: .light))
            }
            .buttonStyle(.plain)
            .foregroundStyle(Midnight.faint)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
        .background(Midnight.void)
        .overlay(alignment: .top) { Rectangle().fill(Midnight.cardEdge).frame(height: 1) }
    }
}

// MARK: - Ornaments

/// A thin line-art sun easing over its horizon — the only drawing in the app.
struct MidnightSun: View {
    var risen: Bool
    var body: some View {
        ZStack(alignment: .bottom) {
            Circle()
                .stroke(Midnight.sand, lineWidth: 1.2)
                .frame(width: 14, height: 14)
                .offset(y: risen ? -2 : 9)
                .clipShape(Rectangle().offset(y: -0.6))
            Rectangle().fill(Midnight.faint).frame(height: 1)
        }
        .animation(.easeOut(duration: 1.3), value: risen)
    }
}

struct SandButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12.5, design: .serif))
            .foregroundStyle(configuration.isPressed ? Midnight.void.opacity(0.7) : Midnight.void)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(Capsule().fill(Midnight.sand))
    }
}
