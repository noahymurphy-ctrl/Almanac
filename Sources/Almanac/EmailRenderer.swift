import Foundation

/// Renders the Brief as the Mono edition: black ink on white, monospaced,
/// hairline rules, one ringed glyph per section. Table-based and inline-
/// styled so Gmail and Apple Mail render it identically.
enum EmailRenderer {
    typealias H = Mono.Hex

    static let mono = "'SF Mono', SFMono-Regular, Menlo, Consolas, 'Courier New', monospace"

    static func render(_ brief: Brief) -> String {
        var sections: [String] = []
        sections.append(masthead(brief: brief))
        if let alert = brief.alertHeadline { sections.append(alertBand(alert)) }
        sections.append(section("&#9728;&#xFE0E;", "THIS MORNING", lead(brief.lead)))
        if let w = brief.weather { sections.append(section("&#9729;&#xFE0E;", "WEATHER", weather(w))) }
        sections.append(section("&#9633;", "THE DAY", day(brief.events)))
        if !brief.tasks.isEmpty { sections.append(section("&#10003;", "TASKS", tasks(brief.tasks))) }
        if let m = brief.miles { sections.append(section("&#8599;", "MILES", miles(m))) }
        sections.append(section("&#9993;&#xFE0E;", "INBOX", inbox(brief)))
        sections.append(section("&#9635;", "TODAY'S STUDY", study(brief.pick)))
        sections.append(colophon(brief))

        return """
        <!DOCTYPE html>
        <html lang="en">
        <head>
        <meta charset="utf-8">
        <meta name="viewport" content="width=device-width, initial-scale=1">
        <meta name="color-scheme" content="light">
        <meta name="supported-color-schemes" content="light">
        <title>Almanac</title>
        </head>
        <body style="margin:0; padding:0; background-color:\(H.paper);">
        <table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="background-color:\(H.paper);">
        <tr><td align="center" style="padding:26px 12px;">
        <table role="presentation" width="560" cellpadding="0" cellspacing="0"
               style="width:560px; max-width:100%;">
        <tr><td>
        \(sections.joined(separator: "\n"))
        </td></tr>
        </table>
        </td></tr>
        </table>
        </body>
        </html>
        """
    }

    // MARK: Masthead

    private static func masthead(brief: Brief) -> String {
        let date = Date().formatted(.dateTime.weekday(.wide).month(.wide).day()).lowercased()
        var astro: [String] = []
        if let sr = brief.sunrise, let ss = brief.sunset {
            astro.append("sun \(sr.lowercased()) - \(ss.lowercased())")
        }
        astro.append(brief.moonName.lowercased())
        return """
        <table role="presentation" width="100%" cellpadding="0" cellspacing="0">
        <tr>
          <td style="font-family:\(mono); font-size:13px; font-weight:bold; letter-spacing:5px;
                     color:\(H.ink);">\(ring("&#9728;&#xFE0E;")) &nbsp;ALMANAC</td>
          <td align="right" style="font-family:\(mono); font-size:11px; color:\(H.faint);">NO. \(brief.edition)</td>
        </tr>
        </table>
        <div style="font-family:\(mono); font-size:12px; color:\(H.dim); padding:14px 0 2px 0;">\(date)</div>
        <div style="font-family:\(mono); font-size:11px; color:\(H.faint);">
          \(astro.joined(separator: " &nbsp;&middot;&nbsp; ")) &nbsp;&middot;&nbsp; \(escape(brief.placeLabel.lowercased()))</div>
        <div style="border-top:2px solid \(H.ink); margin:16px 0 0 0;"></div>
        """
    }

    // MARK: Building blocks

    /// A ringed glyph — the email cousin of the app's line icons.
    private static func ring(_ glyph: String) -> String {
        """
        <span style="display:inline-block; width:20px; height:20px; line-height:20px;
                     border:1.5px solid \(H.ink); border-radius:50%; text-align:center;
                     font-size:11px; color:\(H.ink); vertical-align:middle;">\(glyph)</span>
        """
    }

    private static func section(_ glyph: String, _ label: String, _ body: String) -> String {
        """
        <div style="border-bottom:1px solid \(H.rule); padding:18px 0;">
          <div style="font-family:\(mono); font-size:11px; font-weight:bold; letter-spacing:2.5px;
                      color:\(H.ink); padding-bottom:12px;">\(ring(glyph))&nbsp; \(label)</div>
          \(body)
        </div>
        """
    }

    private static func alertBand(_ alert: String) -> String {
        """
        <table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="margin-top:16px;">
        <tr><td style="background-color:\(H.ink); padding:10px 14px; font-family:\(mono);
                       font-size:11px; font-weight:bold; letter-spacing:1.5px; color:\(H.paper);
                       text-align:center;">&#9650; \(escape(alert.uppercased()))</td></tr>
        </table>
        """
    }

    private static func lead(_ text: String) -> String {
        """
        <div style="font-family:\(mono); font-size:13px; line-height:1.75; color:\(H.ink);">\(escape(text))</div>
        """
    }

    private static func weather(_ w: WeatherBlock) -> String {
        let rain = w.rainWindow.map {
            "<div style=\"font-family:\(mono); font-size:12px; color:\(H.dim); padding-top:8px;\">* \(escape($0.lowercased()))</div>"
        } ?? ""
        return """
        <table role="presentation" cellpadding="0" cellspacing="0">
        <tr>
          <td style="font-family:\(mono); font-size:34px; font-weight:bold; color:\(H.ink);
                     padding-right:14px;">\(w.now)&#176;</td>
          <td style="font-family:\(mono); font-size:12px; color:\(H.ink); line-height:1.5;">
            \(escape(w.summary.lowercased()))<br>
            <span style="color:\(H.dim);">high \(w.high) &nbsp;low \(w.low)\(w.uvMax.map { $0 >= 7 ? " &nbsp;uv \($0)" : "" } ?? "")</span>
          </td>
        </tr>
        </table>
        \(rain)
        """
    }

    private static func day(_ events: [DayEvent]) -> String {
        guard !events.isEmpty else {
            return "<div style=\"font-family:\(mono); font-size:12px; color:\(H.dim);\">no appointments - the day is yours.</div>"
        }
        return events.map { e in
            let loc = e.location.map {
                "<div style=\"font-family:\(mono); font-size:11px; color:\(H.faint);\">\(escape($0.lowercased()))</div>"
            } ?? ""
            return """
            <table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="margin-bottom:8px;">
            <tr>
              <td style="width:72px; vertical-align:top; font-family:\(mono); font-size:12px;
                         font-weight:bold; color:\(H.ink); white-space:nowrap;">\(e.time.lowercased().replacingOccurrences(of: " ", with: ""))</td>
              <td style="vertical-align:top; font-family:\(mono); font-size:12.5px; color:\(H.ink);">\(escape(e.title))\(loc)</td>
            </tr>
            </table>
            """
        }.joined()
    }

    private static func tasks(_ tasks: [TaskLine]) -> String {
        tasks.map { t in
            let mark = t.overdue ? "&#9679;" : "&#9675;"   // ● / ○
            let tag = t.overdue
                ? "<span style=\"font-weight:bold; letter-spacing:1px;\">&nbsp;OVERDUE</span>"
                : "<span style=\"color:\(H.faint);\">&nbsp;\(escape(t.dueLabel?.lowercased() ?? ""))</span>"
            return """
            <div style="font-family:\(mono); font-size:12.5px; color:\(H.ink); padding-bottom:7px;">
              \(mark)&nbsp; \(escape(t.title))\(tag)</div>
            """
        }.joined()
    }

    private static func miles(_ m: MilesBlock) -> String {
        let fraction = max(0, min(1, m.weekMiles / max(m.goal, 0.1)))
        let pct = Int(fraction * 100)
        let last = m.lastActivity.map {
            "<div style=\"font-family:\(mono); font-size:11px; color:\(H.faint); padding-top:5px;\">last out: \(escape($0.lowercased()))</div>"
        } ?? ""
        return """
        <div style="font-family:\(mono); font-size:13px; color:\(H.ink); padding-bottom:8px;">
          <span style="font-size:22px; font-weight:bold;">\(trim(m.weekMiles))</span>
          <span style="color:\(H.dim);">/ \(trim(m.goal)) mi</span>
        </div>
        <table role="presentation" width="100%" cellpadding="0" cellspacing="0">
        <tr><td style="background-color:\(H.rule); height:6px; font-size:0; line-height:0;">
          <table role="presentation" width="\(pct)%" cellpadding="0" cellspacing="0">
          <tr><td style="background-color:\(H.ink); height:6px; font-size:0; line-height:0;">&nbsp;</td></tr>
          </table>
        </td></tr>
        </table>
        <div style="font-family:\(mono); font-size:11px; color:\(H.dim); padding-top:7px;">\(escape(m.note.lowercased()))</div>
        \(last)
        """
    }

    private static func inbox(_ brief: Brief) -> String {
        if let error = brief.inboxError {
            return "<div style=\"font-family:\(mono); font-size:12px; color:\(H.ink);\">scan failed: \(escape(error.lowercased()))</div>"
        }
        if !brief.inboxConnected {
            return "<div style=\"font-family:\(mono); font-size:12px; color:\(H.dim);\">add a gmail app password in almanac's settings to flag mail that needs a reply.</div>"
        }
        if brief.inbox.isEmpty {
            return "<div style=\"font-family:\(mono); font-size:12px; color:\(H.dim);\">nothing waiting on a reply.</div>"
        }
        return brief.inbox.map { m in
            """
            <div style="padding-bottom:8px;">
              <span style="font-family:\(mono); font-size:12.5px; font-weight:bold; color:\(H.ink);">\(escape(m.fromName))</span>
              <span style="font-family:\(mono); font-size:10.5px; color:\(H.faint);">&nbsp;\(escape(m.ageLabel))</span>
              <div style="font-family:\(mono); font-size:12px; color:\(H.dim);">\(escape(m.subject))</div>
            </div>
            """
        }.joined()
    }

    private static func study(_ pick: DesignPick) -> String {
        """
        <table role="presentation" width="100%" cellpadding="0" cellspacing="0">
        <tr><td style="border:1.5px solid \(H.ink); padding:14px 16px;">
          <div style="font-family:\(mono); font-size:10px; letter-spacing:1.5px; color:\(H.faint);
                      padding-bottom:4px;">\(escape(pick.category.lowercased()))</div>
          <a href="\(pick.url)" style="font-family:\(mono); font-size:14px; font-weight:bold;
                      color:\(H.ink); text-decoration:underline;">\(escape(pick.title)) -&gt;</a>
          <div style="font-family:\(mono); font-size:11.5px; line-height:1.6; color:\(H.dim);
                      padding-top:5px;">\(escape(pick.blurb))</div>
        </td></tr>
        </table>
        """
    }

    private static func colophon(_ brief: Brief) -> String {
        """
        <div style="border-top:2px solid \(H.ink); margin-top:0;"></div>
        <div style="text-align:center; font-family:\(mono); font-size:10px; color:\(H.faint);
                    line-height:1.8; padding:14px 0;">
          set while you slept &middot; no. \(brief.edition) &middot; \(brief.generatedAt.formatted(date: .omitted, time: .shortened).lowercased())</div>
        """
    }

    // MARK: Plain-text alternative

    static func renderText(_ brief: Brief) -> String {
        var lines: [String] = ["ALMANAC — \(Date().formatted(.dateTime.weekday(.wide).month(.wide).day()))", ""]
        if let alert = brief.alertHeadline { lines.append("⚠ \(alert)"); lines.append("") }
        lines.append(brief.lead)
        lines.append("")
        if let w = brief.weather {
            lines.append("WEATHER: \(w.summary), \(w.now)° now, high \(w.high)° / low \(w.low)°")
            if let rain = w.rainWindow { lines.append(rain) }
            lines.append("")
        }
        lines.append("THE DAY:")
        if brief.events.isEmpty { lines.append("  No appointments.") }
        for e in brief.events { lines.append("  \(e.time)  \(e.title)") }
        if !brief.tasks.isEmpty {
            lines.append("")
            lines.append("TASKS:")
            for t in brief.tasks {
                lines.append("  [\(t.overdue ? "!" : " ")] \(t.title)\(t.dueLabel.map { " (\($0))" } ?? "")")
            }
        }
        if let m = brief.miles {
            lines.append("")
            lines.append("MILES: \(trim(m.weekMiles)) of \(trim(m.goal)) this week. \(m.note)")
        }
        if !brief.inbox.isEmpty {
            lines.append("")
            lines.append("INBOX:")
            for i in brief.inbox { lines.append("  \(i.fromName): \(i.subject) (\(i.ageLabel))") }
        }
        lines.append("")
        lines.append("TODAY'S STUDY: \(brief.pick.title) — \(brief.pick.blurb) \(brief.pick.url)")
        return lines.joined(separator: "\n")
    }

    // MARK: Helpers

    private static func escape(_ s: String) -> String {
        s.replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
    }

    private static func trim(_ v: Double) -> String {
        v == v.rounded() ? String(Int(v)) : String(format: "%.1f", v)
    }
}
