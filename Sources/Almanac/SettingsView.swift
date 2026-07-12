import ServiceManagement
import SwiftUI

/// Settings, same ink-on-white monospace system as the panel.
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
    @State private var testResult: String?
    @State private var testing = false

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    HStack(spacing: 7) {
                        GlyphView(glyph: .gear, size: 13)
                        Text("SETTINGS")
                            .font(Mono.type(11, .bold))
                            .kerning(2.5)
                            .foregroundStyle(Mono.ink)
                    }
                    Spacer()
                    Button("DONE") { save(); dismiss() }
                        .buttonStyle(InkButton())
                }
                .padding(.bottom, 18)

                sectionRule("DELIVERY", glyph: .mail)
                field("your email", text: $email, prompt: "you@anywhere.com")
                Text("with just an email, the brief rides your mac's mail app as plain text. add the gmail app password below and it arrives as the designed edition instead - plus the inbox scan.")
                    .font(Mono.type(10))
                    .foregroundStyle(Mono.faint)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.bottom, 10)
                row("delivery time") {
                    DatePicker("", selection: $deliveryTime, displayedComponents: .hourAndMinute)
                        .labelsHidden()
                }
                if let result = testResult {
                    Text(result.lowercased())
                        .font(Mono.type(10, .bold))
                        .foregroundStyle(Mono.ink)
                        .padding(.vertical, 4)
                }
                Button(testing ? "SENDING..." : "SEND ONE NOW") {
                    save()
                    testing = true
                    testResult = nil
                    Task {
                        testResult = await engine.sendTest() ?? "delivered - check your inbox."
                        testing = false
                    }
                }
                .buttonStyle(InkButton())
                .disabled(testing || email.isEmpty)
                .padding(.top, 6)
                .padding(.bottom, 18)

                sectionRule("GMAIL - THE DESIGNED EDITION", glyph: .sun)
                field("gmail address", text: $gmail, prompt: "you@gmail.com")
                secureField("app password", text: $password, prompt: "16-letter app password")
                Button("open google app passwords ->") {
                    NSWorkspace.shared.open(URL(string: "https://myaccount.google.com/apppasswords")!)
                }
                .buttonStyle(.plain)
                .font(Mono.type(10.5))
                .foregroundStyle(Mono.ink)
                .underline()
                .padding(.bottom, 18)

                sectionRule("THE DAY", glyph: .calendar)
                row("city") {
                    TextField("Biloxi", text: $city)
                        .textFieldStyle(.plain)
                        .font(Mono.type(12))
                        .foregroundStyle(Mono.ink)
                }
                row("weekly miles") {
                    HStack {
                        Slider(value: $goal, in: 5...40, step: 1).tint(Mono.ink)
                        Text("\(Int(goal))")
                            .font(Mono.type(11, .bold))
                            .foregroundStyle(Mono.ink)
                            .frame(width: 26)
                    }
                }
                row("start at login") {
                    Toggle("", isOn: $launchAtLogin)
                        .labelsHidden()
                        .toggleStyle(.switch)
                        .tint(Mono.ink)
                        .onChange(of: launchAtLogin) { _, on in
                            try? on ? SMAppService.mainApp.register() : SMAppService.mainApp.unregister()
                        }
                }
                .padding(.bottom, 18)

                HStack {
                    Text("almanac - mono edition")
                        .font(Mono.type(9.5))
                        .foregroundStyle(Mono.faint)
                    Spacer()
                    Button("QUIT ALMANAC") { NSApp.terminate(nil) }
                        .buttonStyle(.plain)
                        .font(Mono.type(10, .bold))
                        .kerning(1)
                        .foregroundStyle(Mono.ink)
                        .underline()
                }
            }
            .padding(22)
        }
        .frame(width: 384, height: 600)
        .background(Mono.paper)
        .preferredColorScheme(.light)
        .onDisappear { save() }
    }

    // MARK: Pieces

    private func sectionRule(_ label: String, glyph: Glyph) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Rectangle().fill(Mono.rule).frame(height: 1)
            HStack(spacing: 7) {
                GlyphView(glyph: glyph, size: 12)
                Text(label)
                    .font(Mono.type(10, .bold))
                    .kerning(2)
                    .foregroundStyle(Mono.ink)
            }
        }
        .padding(.bottom, 10)
    }

    private func row(_ label: String, @ViewBuilder content: () -> some View) -> some View {
        HStack(spacing: 12) {
            Text(label)
                .font(Mono.type(11))
                .foregroundStyle(Mono.dim)
                .frame(width: 110, alignment: .leading)
            content()
        }
        .padding(.vertical, 5)
    }

    private func field(_ label: String, text: Binding<String>, prompt: String) -> some View {
        labeledWell(label) {
            TextField(prompt, text: text)
                .textFieldStyle(.plain)
                .font(Mono.type(12))
                .foregroundStyle(Mono.ink)
        }
    }

    private func secureField(_ label: String, text: Binding<String>, prompt: String) -> some View {
        labeledWell(label) {
            SecureField(prompt, text: text)
                .textFieldStyle(.plain)
                .font(Mono.type(12))
                .foregroundStyle(Mono.ink)
        }
    }

    private func labeledWell(_ label: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label)
                .font(Mono.type(10))
                .foregroundStyle(Mono.dim)
            content()
                .padding(.vertical, 7)
                .padding(.horizontal, 9)
                .background(Rectangle().fill(Mono.wash))
                .overlay(Rectangle().strokeBorder(Mono.rule, lineWidth: 1))
        }
        .padding(.bottom, 8)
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
