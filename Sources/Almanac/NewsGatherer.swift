import Foundation

/// Pulls general top headlines from NPR's public RSS feed — no API key,
/// no personalization, just what's leading the news this morning.
enum NewsGatherer {
    static let feedURL = URL(string: "https://feeds.npr.org/1001/rss.xml")!

    /// Top headlines, in feed order.
    static func topHeadlines(limit: Int = 6) async -> [String] {
        guard let (data, _) = try? await URLSession.shared.data(from: feedURL) else { return [] }
        let parser = XMLParser(data: data)
        let delegate = RSSTitleCollector()
        parser.delegate = delegate
        parser.parse()
        return Array(delegate.titles.prefix(limit))
    }
}

/// Collects <title> text found inside each <item>, skipping the channel's
/// own title (the first <title> encountered, outside any <item>).
private final class RSSTitleCollector: NSObject, XMLParserDelegate {
    var titles: [String] = []
    private var insideItem = false
    private var insideTitle = false
    private var current = ""

    func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?,
                qualifiedName qName: String?, attributes attributeDict: [String: String] = [:]) {
        if elementName == "item" { insideItem = true }
        if elementName == "title" { insideTitle = true; current = "" }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        if insideTitle { current += string }
    }

    func parser(_ parser: XMLParser, didEndElement elementName: String, namespaceURI: String?,
                qualifiedName qName: String?) {
        if elementName == "title" {
            insideTitle = false
            if insideItem {
                let trimmed = current.trimmingCharacters(in: .whitespacesAndNewlines)
                if !trimmed.isEmpty { titles.append(trimmed) }
            }
        }
        if elementName == "item" { insideItem = false }
    }
}
