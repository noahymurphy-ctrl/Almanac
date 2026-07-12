import Foundation

/// Renders the Brief as a hand-typeset broadsheet email: single 600px
/// column on oyster paper, serif throughout, brass section labels,
/// table-based so it survives Gmail and Apple Mail alike.
enum EmailRenderer {
    typealias H = Tidewater.Hex

    static let serif = "Georgia, 'Iowan Old Style', 'Times New Roman', serif"

    static func render(_ brief: Brief) -> String {
        let date = Date().formatted(.dateTime.weekday(.wide).month(.wide).day().year())
        var sections: [String] = []

        sections.append(masthead(brief: brief, date: date))
        if let alert = brief.alertHeadline { sections.append(alertBand(alert)) }
        sections.append(leadSection(brief.lead))
        if let w = brief.weather { sections.append(weatherSection(w)) }
        sections.append(daySection(events: brief.events))
        if !brief.tasks.isEmpty { sections.append(tasksSection(brief.tasks)) }
        if let m = brief.miles { sections.append(milesSection(m)) }
        sections.append(inboxSection(brief.inbox, connected: brief.inboxConnected))
        sections.append(studySection(brief.pick))
        sections.append(colophon(brief: brief))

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
        <body style="margin:0; padding:0; background-color:\(H.paperDeep);">
        <table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="background-color:\(H.paperDeep);">
        <tr><td align="center" style="padding:28px 12px;">
        <table role="presentation" width="600" cellpadding="0" cellspacing="0"
               style="width:600px; max-width:100%; background-color:\(H.paper); border:1px solid \(H.rule);">
        <tr><td style="padding:40px 44px 32px 44px;">
        \(sections.joined(separator: "\n"))
        </td></tr>
        </table>
        <table role="presentation" width="600" cellpadding="0" cellspacing="0" style="width:600px; max-width:100%;">
        <tr><td align="center" style="padding:16px 0 8px 0; font-family:\(serif); font-size:11px; color:\(H.haze); letter-spacing:0.08em;">
        SET BEFORE DAWN &nbsp;·&nbsp; \(brief.placeLabel.uppercased())
        </td></tr>
        </table>
        </td></tr>
        </table>
        </body>
        </html>
        """
    }

    // MARK: Masthead

    private static func masthead(brief: Brief, date: String) -> String {
        var astro: [String] = []
        if let sr = brief.sunrise { astro.append("Sunrise \(sr.lowercased())") }
        if let ss = brief.sunset { astro.append("Sunset \(ss.lowercased())") }
        astro.append(brief.moonName)
        return """
        <div style="text-align:center;">
          <div style="font-family:\(serif); font-size:13px; color:\(H.brass);">&#9670;</div>
          <div style="font-family:\(serif); font-size:34px; font-weight:bold; letter-spacing:0.42em;
                      color:\(H.ink); padding:6px 0 2px 0.42em; text-indent:0.21em;">ALMANAC</div>
          <div style="font-family:\(serif); font-size:12px; letter-spacing:0.18em; color:\(H.inkSoft);
                      text-transform:uppercase; padding-bottom:4px;">
            \(date) &nbsp;·&nbsp; \(brief.placeLabel) &nbsp;·&nbsp; No.&nbsp;\(brief.edition)
          </div>
          <div style="font-family:\(serif); font-size:12px; font-style:italic; color:\(H.haze); padding-bottom:16px;">
            \(astro.joined(separator: " &nbsp;·&nbsp; "))
          </div>
        </div>
        <div style="border-top:3px double \(H.ink); border-bottom:1px solid \(H.rule); height:2px; margin-bottom:24px;"></div>
        """
    }

    // MARK: Building blocks

    private static func label(_ text: String) -> String {
        """
        <div style="font-family:\(serif); font-size:11px; font-weight:bold; letter-spacing:0.24em;
                    color:\(H.brass); text-transform:uppercase; padding-bottom:10px;">\(text)</div>
        """
    }

    private static func rule() -> String {
        "<div style=\"border-top:1px solid \(H.rule); margin:22px 0;\"></div>"
    }

    private static func alertBand(_ alert: String) -> String {
        """
        <table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="margin-bottom:22px;">
        <tr><td style="background-color:\(H.clay); padding:10px 16px; font-family:\(serif);
                       font-size:13px; font-weight:bold; letter-spacing:0.08em; color:\(H.paper);
                       text-transform:uppercase; text-align:center;">&#9888;&nbsp; \(escape(alert))</td></tr>
        </table>
        """
    }

    private static func leadSection(_ lead: String) -> String {
        guard let first = lead.first else { return "" }
        let rest = escape(String(lead.dropFirst()))
        return """
        \(label("The Morning Line"))
        <div style="font-family:\(serif); font-size:17px; line-height:1.65; color:\(H.ink);">
          <span style="font-size:44px; line-height:0.9; font-weight:bold; color:\(H.brass);
                       float:left; padding:4px 8px 0 0;">\(first)</span>\(rest)
        </div>
        <div style="clear:both;"></div>
        \(rule())
        """
    }

    private static func weatherSection(_ w: WeatherBlock) -> String {
        var notes: [String] = []
        if let rain = w.rainWindow { notes.append(escape(rain)) }
        if let uv = w.uvMax, uv >= 7 { notes.append("UV peaks at \(uv) — hat weather") }
        let noteLine = notes.isEmpty ? "No rain in today's picture." : notes.joined(separator: " &nbsp;·&nbsp; ")
        return """
        \(label("The Weather"))
        <table role="presentation" width="100%" cellpadding="0" cellspacing="0">
        <tr>
          <td style="font-family:\(serif); font-size:46px; color:\(H.ink); width:110px;
                     vertical-align:top;">\(w.now)&#176;</td>
          <td style="vertical-align:top; padding-top:6px;">
            <div style="font-family:\(serif); font-size:16px; color:\(H.ink);">\(w.summary)</div>
            <div style="font-family:\(serif); font-size:13px; color:\(H.inkSoft); padding-top:3px;">
              High \(w.high)&#176; &nbsp;/&nbsp; Low \(w.low)&#176;</div>
          </td>
        </tr>
        </table>
        <div style="font-family:\(serif); font-size:13px; font-style:italic; color:\(H.inkSoft); padding-top:8px;">
          \(noteLine)</div>
        \(rule())
        """
    }

    private static func daySection(events: [DayEvent]) -> String {
        var rows: String
        if events.isEmpty {
            rows = """
            <div style="font-family:\(serif); font-size:15px; font-style:italic; color:\(H.haze);">
              No appointments — the day is yours.</div>
            """
        } else {
            rows = events.map { e in
                let location = e.location.map {
                    "<div style=\"font-family:\(serif); font-size:12px; color:\(H.haze);\">\(escape($0))</div>"
                } ?? ""
                return """
                <table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="margin-bottom:9px;">
                <tr>
                  <td style="width:86px; vertical-align:top; font-family:\(serif); font-size:13px;
                             font-weight:bold; color:\(H.brass); white-space:nowrap;">\(e.time.lowercased())</td>
                  <td style="vertical-align:top;">
                    <div style="font-family:\(serif); font-size:15px; color:\(H.ink);">\(escape(e.title))</div>
                    \(location)
                  </td>
                </tr>
                </table>
                """
            }.joined()
        }
        return "\(label("The Day"))\(rows)\(rule())"
    }

    private static func tasksSection(_ tasks: [TaskLine]) -> String {
        let rows = tasks.map { t in
            let due: String
            if t.overdue {
                due = """
                <span style="font-size:11px; font-weight:bold; letter-spacing:0.12em; color:\(H.clay);
                             text-transform:uppercase;">Overdue\(t.dueLabel.map { " · \(escape($0))" } ?? "")</span>
                """
            } else {
                due = "<span style=\"font-size:12px; color:\(H.haze);\">\(escape(t.dueLabel ?? ""))</span>"
            }
            return """
            <table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="margin-bottom:8px;">
            <tr>
              <td style="width:18px; vertical-align:top; padding-top:3px;">
                <div style="width:9px; height:9px; border:1.5px solid \(t.overdue ? H.clay : H.haze);"></div></td>
              <td style="font-family:\(serif); font-size:15px; color:\(H.ink);">\(escape(t.title))
                &nbsp; \(due)</td>
            </tr>
            </table>
            """
        }.joined()
        return "\(label("Tasks"))\(rows)\(rule())"
    }

    private static func milesSection(_ m: MilesBlock) -> String {
        let fraction = max(0, min(1, m.weekMiles / max(m.goal, 0.1)))
        let pct = Int(fraction * 100)
        let filled = fraction >= 1 ? H.tidepool : H.tidepool
        let last = m.lastActivity.map {
            "<div style=\"font-family:\(serif); font-size:12px; color:\(H.haze); padding-top:6px;\">Last out: \(escape($0))</div>"
        } ?? ""
        return """
        \(label("The Week's Miles"))
        <div style="font-family:\(serif); font-size:15px; color:\(H.ink); padding-bottom:8px;">
          <span style="font-size:22px; font-weight:bold;">\(trim(m.weekMiles))</span>
          <span style="color:\(H.inkSoft);"> of \(trim(m.goal)) miles</span>
          &nbsp;<span style="font-size:13px; font-style:italic; color:\(H.inkSoft);">\(escape(m.note))</span>
        </div>
        <table role="presentation" width="100%" cellpadding="0" cellspacing="0">
        <tr><td style="background-color:\(H.track); height:8px; font-size:0; line-height:0;">
          <table role="presentation" width="\(pct)%" cellpadding="0" cellspacing="0">
          <tr><td style="background-color:\(filled); height:8px; font-size:0; line-height:0;">&nbsp;</td></tr>
          </table>
        </td></tr>
        </table>
        \(last)
        \(rule())
        """
    }

    private static func inboxSection(_ inbox: [InboxLine], connected: Bool) -> String {
        var body: String
        if !connected {
            body = """
            <div style="font-family:\(serif); font-size:14px; font-style:italic; color:\(H.haze);">
              Gmail isn't connected yet — open Almanac's settings on the Mac and add an app password
              to see which messages actually need a reply.</div>
            """
        } else if inbox.isEmpty {
            body = """
            <div style="font-family:\(serif); font-size:15px; font-style:italic; color:\(H.haze);">
              Nothing waiting on a reply. A clean slate.</div>
            """
        } else {
            body = inbox.map { m in
                """
                <div style="padding-bottom:9px;">
                  <span style="font-family:\(serif); font-size:15px; font-weight:bold; color:\(H.ink);">\(escape(m.fromName))</span>
                  <span style="font-family:\(serif); font-size:12px; color:\(H.haze);">&nbsp;\(escape(m.ageLabel))</span>
                  <div style="font-family:\(serif); font-size:14px; color:\(H.inkSoft);">\(escape(m.subject))</div>
                </div>
                """
            }.joined()
        }
        return "\(label("The Inbox"))\(body)\(rule())"
    }

    private static func studySection(_ pick: DesignPick) -> String {
        """
        \(label("Today's Study"))
        <table role="presentation" width="100%" cellpadding="0" cellspacing="0">
        <tr><td style="border:1px solid \(H.brass); padding:16px 18px;">
          <div style="font-family:\(serif); font-size:11px; letter-spacing:0.18em; color:\(H.brass);
                      text-transform:uppercase; padding-bottom:5px;">\(escape(pick.category))</div>
          <a href="\(pick.url)" style="font-family:\(serif); font-size:18px; font-weight:bold;
                      color:\(H.ink); text-decoration:underline; text-decoration-color:\(H.brassPale);">\(escape(pick.title))</a>
          <div style="font-family:\(serif); font-size:14px; line-height:1.5; color:\(H.inkSoft);
                      padding-top:5px;">\(escape(pick.blurb))</div>
        </td></tr>
        </table>
        """
    }

    private static func colophon(brief: Brief) -> String {
        """
        <div style="border-top:1px solid \(H.rule); border-bottom:3px double \(H.ink);
                    height:2px; margin:26px 0 14px 0;"></div>
        <div style="text-align:center; font-family:\(serif); font-size:11px; font-style:italic;
                    color:\(H.haze); line-height:1.7;">
          Set by Almanac while you slept · Edition No. \(brief.edition)<br>
          Calendar, weather, miles &amp; mail gathered at \(brief.generatedAt.formatted(date: .omitted, time: .shortened).lowercased())
        </div>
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
