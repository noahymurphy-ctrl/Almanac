import Foundation

/// Talks to the bundled mail_bridge.py (system python3, stdlib only) for
/// Gmail IMAP scanning and SMTP sending — the same no-dependency pattern
/// BeamBoard's Strava sync uses.
enum MailBridge {
    struct ScanResult: Codable {
        struct Message: Codable {
            let from_name: String
            let from_email: String
            let subject: String
            let age_hours: Int
        }
        let ok: Bool
        let error: String?
        let messages: [Message]?
    }
    struct SendResult: Codable {
        let ok: Bool
        let error: String?
    }

    static var credentials: (email: String, password: String)? {
        let email = AlmanacSettings.gmailAddress
        guard !email.isEmpty, let password = Keychain.loadPassword(), !password.isEmpty else { return nil }
        return (email, password)
    }

    static func scanInbox(max: Int = 4) async -> [InboxLine] {
        guard let creds = credentials else { return [] }
        let request: [String: Any] = ["mode": "scan", "email": creds.email,
                                      "password": creds.password, "max": max]
        guard let data = await run(request),
              let result = try? JSONDecoder().decode(ScanResult.self, from: data),
              result.ok, let messages = result.messages else { return [] }
        return messages.map { m in
            let age: String
            switch m.age_hours {
            case 0: age = "just now"
            case 1: age = "1h ago"
            case ..<24: age = "\(m.age_hours)h ago"
            default: age = "yesterday"
            }
            return InboxLine(fromName: m.from_name, fromEmail: m.from_email,
                             subject: m.subject, ageLabel: age)
        }
    }

    /// Sends the brief. Returns nil on success, or a human error message.
    static func send(to: String, subject: String, html: String, text: String) async -> String? {
        guard let creds = credentials else { return "Gmail isn't connected yet" }
        let request: [String: Any] = ["mode": "send", "email": creds.email,
                                      "password": creds.password, "to": to,
                                      "subject": subject, "html": html, "text": text]
        guard let data = await run(request) else { return "Mail bridge failed to run" }
        guard let result = try? JSONDecoder().decode(SendResult.self, from: data) else {
            return "Mail bridge returned something unreadable"
        }
        return result.ok ? nil : (result.error ?? "Unknown send error")
    }

    private static func run(_ request: [String: Any]) async -> Data? {
        guard let script = Bundle.main.url(forResource: "mail_bridge", withExtension: "py"),
              let input = try? JSONSerialization.data(withJSONObject: request) else { return nil }
        return await withCheckedContinuation { cont in
            DispatchQueue.global().async {
                let proc = Process()
                proc.executableURL = URL(fileURLWithPath: "/usr/bin/python3")
                proc.arguments = [script.path]
                let inPipe = Pipe(), outPipe = Pipe()
                proc.standardInput = inPipe
                proc.standardOutput = outPipe
                proc.standardError = FileHandle.nullDevice
                do {
                    try proc.run()
                    inPipe.fileHandleForWriting.write(input)
                    inPipe.fileHandleForWriting.closeFile()
                    let out = outPipe.fileHandleForReading.readDataToEndOfFile()
                    proc.waitUntilExit()
                    cont.resume(returning: out)
                } catch {
                    cont.resume(returning: nil)
                }
            }
        }
    }
}
