import AppKit
import Foundation
import Observation
import ServiceManagement

/// Orchestrates each morning: gather → compose → persist → send.
/// One brief per day; it generates at the delivery time if the Mac is
/// awake, or the moment it wakes up after, whichever comes first.
@Observable @MainActor
final class BriefEngine {
    var brief: Brief?
    var generating = false
    var lastError: String?
    var sendStatus: String?      // "Sent 6:00 am" / error text, for the panel footer

    private var timer: Timer?
    private var lastSendAttempt = Date.distantPast
    private var lastInboxScan = Date.distantPast

    func start() async {
        // A 5:45am paper only arrives if the app outlives reboots; register
        // once on first run — the Settings toggle can undo it.
        if !UserDefaults.standard.bool(forKey: "almanac.loginItemOffered") {
            UserDefaults.standard.set(true, forKey: "almanac.loginItemOffered")
            try? SMAppService.mainApp.register()
        }
        await DayGatherer.shared.requestAccess()
        await resolveLocationIfNeeded()

        brief = BriefStore.load(dateKey: AlmanacSettings.dateKey())
        if let b = brief, b.emailSent { sendStatus = "Sent \(deliveryLabel())" }

        // Minute heartbeat + wake-from-sleep both funnel into the same check.
        timer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
            Task { @MainActor in await self?.tick() }
        }
        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in await self?.tick() }
        }
        await tick()
    }

    /// Generate + send when the delivery time has passed and today has no brief yet.
    private func tick() async {
        guard !generating else { return }
        let cal = Calendar.current
        let minuteOfDay = cal.component(.hour, from: Date()) * 60 + cal.component(.minute, from: Date())
        let due = minuteOfDay >= AlmanacSettings.deliveryMinute
        let todayKey = AlmanacSettings.dateKey()
        if brief?.dateKey != todayKey { brief = BriefStore.load(dateKey: todayKey) }
        guard due else { return }
        if brief == nil {
            await generate(sendEmail: true)
        } else if brief?.emailSent == false, !AlmanacSettings.recipient.isEmpty,
                  Date().timeIntervalSince(lastSendAttempt) > 1800 {
            // First attempt failed (permission pending, Mail hiccup, no
            // network at 5:45) — keep trying every half hour until it lands.
            await sendCurrentBrief()
        }
    }

    /// Sends today's brief and records the outcome.
    private func sendCurrentBrief() async {
        guard var b = brief else { return }
        lastSendAttempt = Date()
        let error = await MailBridge.send(
            to: AlmanacSettings.recipient,
            subject: Composer.subject(for: b),
            html: EmailRenderer.render(b),
            text: EmailRenderer.renderText(b))
        if error == nil {
            b.emailSent = true
            sendStatus = "Sent \(Date().formatted(date: .omitted, time: .shortened).lowercased())"
            brief = b
            BriefStore.save(b)
        } else {
            sendStatus = error
        }
    }

    /// Full pipeline. `sendEmail: false` refreshes the panel without re-mailing.
    func generate(sendEmail: Bool) async {
        generating = true
        defer { generating = false }
        lastError = nil

        let goal = AlmanacSettings.weeklyGoalMiles
        let lat = AlmanacSettings.latitude, lon = AlmanacSettings.longitude

        async let weatherTask = WeatherGatherer.fetch(lat: lat, lon: lon)
        async let inboxTask = MailBridge.scanInbox()
        async let headlinesTask = NewsGatherer.topHeadlines()
        let events = DayGatherer.shared.todayEvents()
        let tasks = await DayGatherer.shared.dueTasks()
        var miles = StravaGatherer.weekMiles(goal: goal)
        let weather = await weatherTask
        let (inbox, inboxError) = await inboxTask
        let news = await NewsAI.summarize(headlines: headlinesTask)

        let (lead, milesNote) = Composer.compose(
            events: events, tasks: tasks, weather: weather.block,
            alert: weather.alertHeadline, miles: miles, sunrise: weather.sunrise)
        miles?.note = milesNote

        var newBrief = Brief(
            dateKey: AlmanacSettings.dateKey(),
            generatedAt: Date(),
            edition: AlmanacSettings.edition(),
            lead: lead,
            weather: weather.block,
            alertHeadline: weather.alertHeadline,
            events: events,
            tasks: tasks,
            miles: miles,
            inbox: inbox,
            inboxConnected: MailBridge.credentials != nil,
            inboxError: inboxError,
            news: news,
            pick: DesignShelf.pick(),
            sunrise: weather.sunrise,
            sunset: weather.sunset,
            moonName: WeatherGatherer.moonName(),
            placeLabel: AlmanacSettings.placeLabel,
            emailSent: brief?.emailSent ?? false)

        // Persist first — a slow or blocked send must never cost the edition.
        brief = newBrief
        BriefStore.save(newBrief)

        if sendEmail && !newBrief.emailSent {
            if AlmanacSettings.recipient.isEmpty {
                sendStatus = "add your email in settings to get the morning edition"
            } else {
                await sendCurrentBrief()
            }
        }
    }

    /// Sends a test edition right now, regardless of the once-a-day flag.
    func sendTest() async -> String? {
        await generate(sendEmail: false)
        guard let b = brief else { return "Couldn't gather a brief" }
        let error = await MailBridge.send(
            to: AlmanacSettings.recipient,
            subject: Composer.subject(for: b),
            html: EmailRenderer.render(b),
            text: EmailRenderer.renderText(b))
        if error == nil { sendStatus = "Test sent \(Date().formatted(date: .omitted, time: .shortened).lowercased())" }
        return error
    }

    /// Re-reads the Strava cache so the panel always shows fresh miles
    /// (the sync runs every 15 minutes; opening the panel picks it up).
    func refreshMiles() {
        guard var b = brief,
              var m = StravaGatherer.weekMiles(goal: AlmanacSettings.weeklyGoalMiles) else { return }
        m.note = Composer.milesNote(weekMiles: m.weekMiles, goal: m.goal)
        b.miles = m
        brief = b
        BriefStore.save(b)
    }

    /// Rescans Gmail so the inbox section stays current through the day
    /// (panel open triggers it; throttled to one scan per 5 minutes).
    func refreshInbox() async {
        guard brief != nil, MailBridge.credentials != nil,
              Date().timeIntervalSince(lastInboxScan) > 300 else { return }
        lastInboxScan = Date()
        let (lines, error) = await MailBridge.scanInbox()
        guard var b = brief else { return }
        b.inbox = lines
        b.inboxError = error
        b.inboxConnected = true
        brief = b
        BriefStore.save(b)
    }

    /// Geocode the configured city once, or whenever it changes.
    func resolveLocationIfNeeded(force: Bool = false) async {
        guard force || (AlmanacSettings.latitude == 0 && AlmanacSettings.longitude == 0) else { return }
        if let loc = await WeatherGatherer.geocode(city: AlmanacSettings.city) {
            AlmanacSettings.latitude = loc.lat
            AlmanacSettings.longitude = loc.lon
            AlmanacSettings.placeLabel = loc.label
        }
    }

    private func deliveryLabel() -> String {
        let m = AlmanacSettings.deliveryMinute
        var comps = DateComponents()
        comps.hour = m / 60
        comps.minute = m % 60
        let date = Calendar.current.date(from: comps) ?? Date()
        return date.formatted(date: .omitted, time: .shortened).lowercased()
    }
}
