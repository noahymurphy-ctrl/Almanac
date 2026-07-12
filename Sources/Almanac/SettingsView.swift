import ServiceManagement
import SwiftUI

/// Settings, in the same midnight dress. The only required field is an
/// email address — delivery rides Mail.app until a Gmail app password
/// unlocks the full designed edition.
struct SettingsView: View {
    @Bindable var engine: BriefEngine
    @Environment(\.dismiss) private var dismiss

    @State private var email = AlmanacSettings.recipient
    @State private var city = AlmanacSettings.city
    @State private var deliveryTime = SettingsView.dateFromMinute(AlmanacSettings.deliveryMinute)
    @State private var goal = AlmanacSettings.weeklyGoalMiles
    @State private var gmail = AlmanacSettings.gmailAddress
    @State private var password = Keychain.loadPassword() ?? ""
    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled
    @State private var showUpgrade = false
    @State private var testResult: String?
    @State private var testing = false

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .firstTextBaseline) {
                    Text("settings.")
                        .font(.system(size: 24, weight: .light, design: .serif))
                        .foregroundStyle(Midnight.text)
                    Spacer()
                    Button("done") { save(); dismiss() }
                        .buttonStyle(SandButton())
                }
                .padding(.bottom, 4)

                // — The one field that matters —
                card {
                    whisper("your morning edition")
                    field("email", text: $email, prompt: "you@anywhere.com")
                    Text("that's all it needs — the brief goes out through your Mac's Mail app each morning. the first send asks once for permission to use Mail.")
                        .font(.system(size: 11.5, weight: .light, design: .serif).italic())
                        .foregroundStyle(Midnight.faint)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, 6)
                    if let result = testResult {
                        Text(result.lowercased())
                            .font(.system(size: 11.5, design: .serif).italic())
                            .foregroundStyle(result.lowercased().contains("delivered") ? Midnight.sage : Midnight.clay)
                            .padding(.top, 6)
                    }
                    Button(testing ? "sending…" : "send one now") {
                        save()
                        testing = true
                        testResult = nil
                        Task {
                            testResult = await engine.sendTest() ?? "delivered — check your inbox."
                            testing = false
                        }
                    }
                    .buttonStyle(SandButton())
                    .disabled(testing || email.isEmpty)
                    .padding(.top, 10)
                }

                card {
                    whisper("the day")
                    row("delivery time") {
                        DatePicker("", selection: $deliveryTime, displayedComponents: .hourAndMinute)
                            .labelsHidden()
                    }
                    row("city") {
                        TextField("Biloxi", text: $city)
                            .textFieldStyle(.plain)
                            .foregroundStyle(Midnight.text)
                    }
                    row("weekly miles") {
                        HStack {
                            Slider(value: $goal, in: 5...40, step: 1).tint(Midnight.sand)
                            Text("\(Int(goal))")
                                .font(.system(size: 12, design: .serif).monospacedDigit())
                                .foregroundStyle(Midnight.dim)
                                .frame(width: 26)
                        }
                    }
                    row("start at login") {
                        Toggle("", isOn: $launchAtLogin)
                            .labelsHidden()
                            .toggleStyle(.switch)
                            .tint(Midnight.sage)
                            .onChange(of: launchAtLogin) { _, on in
                                try? on ? SMAppService.mainApp.register() : SMAppService.mainApp.unregister()
                            }
                    }
                }

                // — Optional upgrade —
                card {
                    Button {
                        withAnimation(.easeOut(duration: 0.25)) { showUpgrade.toggle() }
                    } label: {
                        HStack {
                            whisper("the designed edition — optional")
                            Spacer()
                            Image(systemName: showUpgrade ? "chevron.up" : "chevron.down")
                                .font(.system(size: 9, weight: .light))
                                .foregroundStyle(Midnight.faint)
                        }
                    }
                    .buttonStyle(.plain)

                    if showUpgrade {
                        Text("with a gmail app password, the email arrives as the full typeset edition — color, rules, drop caps — and mornings can scan your inbox for mail that needs a reply.")
                            .font(.system(size: 11.5, weight: .light, design: .serif).italic())
                            .foregroundStyle(Midnight.faint)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.bottom, 8)
                        field("gmail address", text: $gmail, prompt: "you@gmail.com")
                        secureField("app password", text: $password, prompt: "16-letter app password")
                        Button("open google app passwords") {
                            NSWorkspace.shared.open(URL(string: "https://myaccount.google.com/apppasswords")!)
                        }
                        .buttonStyle(.plain)
                        .font(.system(size: 11.5, design: .serif))
                        .foregroundStyle(Midnight.sand)
                        .underline(color: Midnight.sand.opacity(0.35))
                        .padding(.top, 8)
                    }
                }

                HStack {
                    Text("almanac · midnight edition")
                        .font(.system(size: 10.5, design: .serif).italic())
                        .foregroundStyle(Midnight.faint)
                    Spacer()
                    Button("quit almanac") { NSApp.terminate(nil) }
                        .buttonStyle(.plain)
                        .font(.system(size: 11.5, design: .serif))
                        .foregroundStyle(Midnight.clay)
                }
                .padding(.horizontal, 4)
                .padding(.top, 4)
            }
            .padding(20)
        }
        .frame(width: 384, height: 600)
        .background(Midnight.void)
        .preferredColorScheme(.dark)
        .onDisappear { save() }
    }

    // MARK: Pieces

    private func card(@ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 0) { content() }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(18)
            .background(Midnight.card)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(Midnight.cardEdge, lineWidth: 1)
            )
    }

    private func whisper(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 11, design: .serif))
            .foregroundStyle(Midnight.faint)
            .padding(.bottom, 8)
    }

    private func row(_ label: String, @ViewBuilder content: () -> some View) -> some View {
        HStack(spacing: 12) {
            Text(label)
                .font(.system(size: 13, weight: .light, design: .serif))
                .foregroundStyle(Midnight.dim)
                .frame(width: 108, alignment: .leading)
            content()
        }
        .padding(.vertical, 5)
    }

    private func field(_ label: String, text: Binding<String>, prompt: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label)
                .font(.system(size: 11, weight: .light, design: .serif))
                .foregroundStyle(Midnight.dim)
            TextField(prompt, text: text)
                .textFieldStyle(.plain)
                .font(.system(size: 14, design: .serif))
                .foregroundStyle(Midnight.text)
                .padding(.vertical, 7)
                .padding(.horizontal, 10)
                .background(RoundedRectangle(cornerRadius: 8).fill(Midnight.void))
                .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Midnight.cardEdge, lineWidth: 1))
        }
        .padding(.bottom, 6)
    }

    private func secureField(_ label: String, text: Binding<String>, prompt: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label)
                .font(.system(size: 11, weight: .light, design: .serif))
                .foregroundStyle(Midnight.dim)
            SecureField(prompt, text: text)
                .textFieldStyle(.plain)
                .font(.system(size: 14, design: .serif))
                .foregroundStyle(Midnight.text)
                .padding(.vertical, 7)
                .padding(.horizontal, 10)
                .background(RoundedRectangle(cornerRadius: 8).fill(Midnight.void))
                .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Midnight.cardEdge, lineWidth: 1))
        }
        .padding(.bottom, 6)
    }

    private func save() {
        AlmanacSettings.recipient = email.trimmingCharacters(in: .whitespaces)
        AlmanacSettings.deliveryMinute = Self.minuteFromDate(deliveryTime)
        AlmanacSettings.weeklyGoalMiles = goal
        AlmanacSettings.gmailAddress = gmail.trimmingCharacters(in: .whitespaces)
        Keychain.savePassword(password.replacingOccurrences(of: " ", with: ""))
        relocate()
    }

    private func relocate() {
        let trimmed = city.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty, trimmed != AlmanacSettings.city || AlmanacSettings.latitude == 0 else { return }
        AlmanacSettings.city = trimmed
        Task { await engine.resolveLocationIfNeeded(force: true) }
    }

    private static func dateFromMinute(_ m: Int) -> Date {
        Calendar.current.date(from: DateComponents(hour: m / 60, minute: m % 60)) ?? Date()
    }
    private static func minuteFromDate(_ d: Date) -> Int {
        Calendar.current.component(.hour, from: d) * 60 + Calendar.current.component(.minute, from: d)
    }
}
