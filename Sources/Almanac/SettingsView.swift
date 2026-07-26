import ServiceManagement
import SwiftUI

/// Settings, in Carbide: same TrackCard sections as the panel.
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

    @State private var scrollClickEnabled = AlmanacSettings.scrollClickEnabled
    @State private var scrollClickPattern = AlmanacSettings.scrollClickPattern
    @State private var scrollClickIntensity = AlmanacSettings.scrollClickIntensity
    @State private var accessibilityGranted = PermissionEvaluator.evaluate(using: AccessibilityChecker()) == .granted

    var body: some View {
        CarbideScrollView {
            VStack(alignment: .leading, spacing: Theme.gap) {
                HStack(alignment: .firstTextBaseline) {
                    Text("SETTINGS")
                        .font(Theme.display(18))
                        .tracking(2)
                        .foregroundStyle(Theme.chalk)
                    Spacer()
                    Button("DONE") { save(); dismiss() }
                        .buttonStyle(CarbideButton())
                }
                .reveal(0)

                TrackCard(title: "Delivery") {
                    VStack(alignment: .leading, spacing: 10) {
                        field("your email", text: $email, prompt: "you@anywhere.com")
                        Text("with just an email, the brief rides your mac's mail app as plain text. add the gmail app password below and it arrives as the designed edition instead — plus the inbox scan.")
                            .font(Theme.body(10))
                            .foregroundStyle(Theme.chalkDim)
                            .fixedSize(horizontal: false, vertical: true)
                        row("delivery time") {
                            DatePicker("", selection: $deliveryTime, displayedComponents: .hourAndMinute)
                                .labelsHidden()
                        }
                        if let result = testResult {
                            Text(result.lowercased())
                                .font(Theme.condensed(10.5))
                                .foregroundStyle(Theme.chalk)
                        }
                        Button(testing ? "SENDING…" : "SEND ONE NOW") {
                            save()
                            testing = true
                            testResult = nil
                            Task {
                                testResult = await engine.sendTest() ?? "delivered — check your inbox."
                                testing = false
                            }
                        }
                        .buttonStyle(CarbideButton())
                        .disabled(testing || email.isEmpty)
                    }
                }.reveal(1)

                TrackCard(title: "Gmail — Designed Edition") {
                    VStack(alignment: .leading, spacing: 10) {
                        field("gmail address", text: $gmail, prompt: "you@gmail.com")
                        secureField("app password", text: $password, prompt: "16-letter app password")
                        Button("open google app passwords →") {
                            NSWorkspace.shared.open(URL(string: "https://myaccount.google.com/apppasswords")!)
                        }
                        .buttonStyle(.plain)
                        .font(Theme.body(10.5))
                        .foregroundStyle(Theme.chalk)
                        .underline()
                    }
                }.reveal(2)

                TrackCard(title: "The Day") {
                    VStack(alignment: .leading, spacing: 4) {
                        row("city") {
                            TextField("Biloxi", text: $city)
                                .textFieldStyle(.plain)
                                .font(Theme.body(12))
                                .foregroundStyle(Theme.chalk)
                        }
                        row("weekly miles") {
                            HStack {
                                Slider(value: $goal, in: 5...40, step: 1).tint(Theme.track)
                                Text("\(Int(goal))")
                                    .font(Theme.mono(11))
                                    .foregroundStyle(Theme.chalk)
                                    .frame(width: 26)
                            }
                        }
                        row("start at login") {
                            Toggle("", isOn: $launchAtLogin)
                                .labelsHidden()
                                .toggleStyle(.switch)
                                .tint(Theme.track)
                                .onChange(of: launchAtLogin) { _, on in
                                    try? on ? SMAppService.mainApp.register() : SMAppService.mainApp.unregister()
                                }
                        }
                    }
                }.reveal(3)

                TrackCard(title: "Scroll Click") {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("a haptic tap on every scroll detent, ported from the standalone ScrollClick app.")
                            .font(Theme.body(10))
                            .foregroundStyle(Theme.chalkDim)
                            .fixedSize(horizontal: false, vertical: true)
                        if !accessibilityGranted {
                            Button("grant accessibility permission →") {
                                NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
                            }
                            .buttonStyle(.plain)
                            .font(Theme.body(10.5))
                            .foregroundStyle(Theme.chalk)
                            .underline()
                        }
                        row("enabled") {
                            Toggle("", isOn: $scrollClickEnabled)
                                .labelsHidden()
                                .toggleStyle(.switch)
                                .tint(Theme.track)
                                .onChange(of: scrollClickEnabled) { _, on in AlmanacSettings.scrollClickEnabled = on }
                        }
                        row("pattern") {
                            Picker("", selection: $scrollClickPattern) {
                                ForEach(HapticPattern.allCases) { pattern in
                                    Text(pattern.displayName).tag(pattern)
                                }
                            }
                            .labelsHidden()
                            .pickerStyle(.menu)
                            .onChange(of: scrollClickPattern) { _, pattern in AlmanacSettings.scrollClickPattern = pattern }
                        }
                        row("intensity") {
                            HStack {
                                Slider(
                                    value: Binding(
                                        get: { Double(scrollClickIntensity) },
                                        set: { scrollClickIntensity = Int($0.rounded()); AlmanacSettings.scrollClickIntensity = scrollClickIntensity }
                                    ),
                                    in: Double(HapticIntensity.range.lowerBound)...Double(HapticIntensity.range.upperBound),
                                    step: 1
                                )
                                .tint(Theme.track)
                                Text("\(scrollClickIntensity)")
                                    .font(Theme.mono(11))
                                    .foregroundStyle(Theme.chalk)
                                    .frame(width: 20)
                            }
                        }
                        Button("TEST HAPTIC") { HapticEngine().performHaptic(pattern: scrollClickPattern, intensity: scrollClickIntensity) }
                            .buttonStyle(CarbideButton())
                    }
                }.reveal(4)

                HStack {
                    Text("almanac — carbide edition")
                        .font(Theme.mono(9.5))
                        .foregroundStyle(Theme.chalkDim)
                    Spacer()
                    Button("QUIT ALMANAC") { NSApp.terminate(nil) }
                        .buttonStyle(.plain)
                        .font(Theme.condensed(10))
                        .tracking(1)
                        .foregroundStyle(Theme.chalk)
                        .underline()
                }
                .reveal(5)
            }
            .padding(16)
        }
        .frame(width: 384, height: 600)
        .background(Theme.asphalt)
        .preferredColorScheme(.dark)
        .onDisappear { save() }
    }

    // MARK: Pieces

    private func row(_ label: String, @ViewBuilder content: () -> some View) -> some View {
        HStack(spacing: 12) {
            Text(label)
                .font(Theme.body(11))
                .foregroundStyle(Theme.chalkDim)
                .frame(width: 100, alignment: .leading)
            content()
        }
        .padding(.vertical, 4)
    }

    private func field(_ label: String, text: Binding<String>, prompt: String) -> some View {
        labeledWell(label) {
            TextField(prompt, text: text)
                .textFieldStyle(.plain)
                .font(Theme.body(12))
                .foregroundStyle(Theme.chalk)
        }
    }

    private func secureField(_ label: String, text: Binding<String>, prompt: String) -> some View {
        labeledWell(label) {
            SecureField(prompt, text: text)
                .textFieldStyle(.plain)
                .font(Theme.body(12))
                .foregroundStyle(Theme.chalk)
        }
    }

    private func labeledWell(_ label: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label)
                .font(Theme.body(10))
                .foregroundStyle(Theme.chalkDim)
            content()
                .padding(.vertical, 7)
                .padding(.horizontal, 9)
                .background(Rectangle().fill(Theme.lane))
                .overlay(Rectangle().strokeBorder(Theme.hairline, lineWidth: 1))
        }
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
