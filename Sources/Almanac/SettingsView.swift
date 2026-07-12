import ServiceManagement
import SwiftUI

/// The back page: where the almanac is configured. Same paper, same type.
struct SettingsView: View {
    @Bindable var engine: BriefEngine
    @Environment(\.dismiss) private var dismiss

    @State private var city = AlmanacSettings.city
    @State private var deliveryTime = SettingsView.dateFromMinute(AlmanacSettings.deliveryMinute)
    @State private var goal = AlmanacSettings.weeklyGoalMiles
    @State private var gmail = AlmanacSettings.gmailAddress
    @State private var password = Keychain.loadPassword() ?? ""
    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled
    @State private var testResult: String?
    @State private var testing = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                SectionLabel(text: "The Back Page — Settings")
                Spacer()
                Button { save(); dismiss() } label: {
                    Text("Done").font(Tidewater.serif(12, .semibold))
                }
                .buttonStyle(BrassButton())
            }
            .padding(.bottom, 16)

            Group {
                row("City") {
                    TextField("Biloxi", text: $city)
                        .textFieldStyle(.plain)
                        .onSubmit { relocate() }
                }
                row("Delivery time") {
                    DatePicker("", selection: $deliveryTime, displayedComponents: .hourAndMinute)
                        .labelsHidden()
                }
                row("Weekly miles goal") {
                    HStack {
                        Slider(value: $goal, in: 5...40, step: 1)
                        Text("\(Int(goal)) mi").font(Tidewater.figures(12)).frame(width: 44)
                    }
                }
                row("Start at login") {
                    Toggle("", isOn: $launchAtLogin)
                        .labelsHidden()
                        .toggleStyle(.switch)
                        .onChange(of: launchAtLogin) { _, on in
                            try? on ? SMAppService.mainApp.register() : SMAppService.mainApp.unregister()
                        }
                }
            }

            SectionDivider()
            SectionLabel(text: "Gmail — sends the brief & scans the inbox")
                .padding(.bottom, 10)

            row("Address") {
                TextField("you@gmail.com", text: $gmail).textFieldStyle(.plain)
            }
            row("App password") {
                SecureField("16-letter app password", text: $password).textFieldStyle(.plain)
            }
            Text("Google → Security → 2-Step Verification → App passwords. Almanac keeps it in your Mac's Keychain and talks only to Gmail.")
                .font(Tidewater.serif(11).italic())
                .foregroundStyle(Tidewater.haze)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 2)

            HStack(spacing: 10) {
                Button("Open Google app passwords") {
                    NSWorkspace.shared.open(URL(string: "https://myaccount.google.com/apppasswords")!)
                }
                .buttonStyle(.plain)
                .font(Tidewater.serif(11))
                .foregroundStyle(Tidewater.brass)
                .underline()

                Spacer()

                Button(testing ? "Sending…" : "Send test brief") {
                    save()
                    testing = true
                    testResult = nil
                    Task {
                        testResult = await engine.sendTest() ?? "Delivered — check your inbox."
                        testing = false
                    }
                }
                .buttonStyle(BrassButton())
                .disabled(testing || gmail.isEmpty || password.isEmpty)
            }
            .padding(.top, 10)

            if let result = testResult {
                Text(result)
                    .font(Tidewater.serif(11).italic())
                    .foregroundStyle(result.contains("Delivered") ? Tidewater.tidepool : Tidewater.clay)
                    .padding(.top, 6)
            }

            Spacer(minLength: 12)
            HStack {
                Text("Almanac · Tidewater edition")
                    .font(Tidewater.serif(10).italic())
                    .foregroundStyle(Tidewater.haze)
                Spacer()
                Button("Quit Almanac") { NSApp.terminate(nil) }
                    .buttonStyle(.plain)
                    .font(Tidewater.serif(11))
                    .foregroundStyle(Tidewater.clay)
            }
        }
        .padding(22)
        .frame(width: 384, height: 560)
        .background(Tidewater.paper)
        .onDisappear { save() }
    }

    private func row(_ label: String, @ViewBuilder content: () -> some View) -> some View {
        HStack(spacing: 12) {
            Text(label)
                .font(Tidewater.serif(12.5))
                .foregroundStyle(Tidewater.inkSoft)
                .frame(width: 118, alignment: .leading)
            content()
                .font(Tidewater.serif(12.5))
        }
        .padding(.vertical, 6)
    }

    private func save() {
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
