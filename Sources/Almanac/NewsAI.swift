import Foundation
#if canImport(FoundationModels)
import FoundationModels
#endif

/// On-device news summarization via Apple's Foundation Models framework
/// (the Apple Intelligence local model — nothing leaves the Mac), mirroring
/// Pacer's CoachAI. Falls back to a plain headline list when the model
/// isn't available.
enum NewsAI {
    static var isModelAvailable: Bool {
        #if canImport(FoundationModels)
        if #available(macOS 26.0, *) {
            if case .available = SystemLanguageModel.default.availability { return true }
        }
        #endif
        return false
    }

    static func summarize(headlines: [String]) async -> NewsBlock {
        guard !headlines.isEmpty else {
            return NewsBlock(summary: "no headlines available right now.", headlines: [], onDevice: false)
        }
        let facts = headlines.enumerated().map { "\($0 + 1). \($1)" }.joined(separator: "\n")
        let prompt = """
        You are a terse morning-brief editor. Using ONLY the headlines below, write a 2–3 sentence \
        summary of what's leading the news this morning. Plain text, no lists, no greetings, no emoji. \
        Headlines:
        \(facts)
        """
        if let text = await generate(prompt) {
            return NewsBlock(summary: text, headlines: headlines, onDevice: true)
        }
        return NewsBlock(summary: fallback(headlines), headlines: headlines, onDevice: false)
    }

    private static func generate(_ prompt: String) async -> String? {
        #if canImport(FoundationModels)
        if #available(macOS 26.0, *) {
            guard case .available = SystemLanguageModel.default.availability else { return nil }
            return await withTaskGroup(of: String?.self) { group in
                group.addTask {
                    do {
                        let session = LanguageModelSession()
                        let response = try await session.respond(to: prompt)
                        let text = response.content.trimmingCharacters(in: .whitespacesAndNewlines)
                        return text.isEmpty ? nil : text
                    } catch {
                        return nil
                    }
                }
                group.addTask {
                    try? await Task.sleep(nanoseconds: 20_000_000_000) // 20s timeout
                    return nil
                }
                let result = await group.next() ?? nil
                group.cancelAll()
                return result
            }
        }
        #endif
        return nil
    }

    private static func fallback(_ headlines: [String]) -> String {
        headlines.prefix(3).joined(separator: " · ")
    }
}
