import Foundation
import SwiftUI
import PriorCore

/// Single source of truth: the day records, the clock, and everything derived from them.
@MainActor
final class AppStore: ObservableObject {
    @Published private(set) var days: [DayRecord]
    @Published private(set) var now: Date
    @Published private(set) var needsPermission: Bool
    @Published private(set) var isSettling = false
    /// Set when a skipped night has just been closed, so its results are shown before moving on.
    @Published private(set) var recoveredKey: String?

    let calendar: Calendar
    private let health: HealthProvider
    /// Demo mode freezes the clock.
    private let fixedNow: Date?
    /// nil in demo mode: nothing is written to disk.
    private let fileURL: URL?

    private static let permissionKey = "hasAskedHealth"
    private static let notificationKey = "hasAskedNotifications"

    init(
        health: HealthProvider,
        days: [DayRecord],
        fixedNow: Date? = nil,
        fileURL: URL? = nil,
        needsPermission: Bool = false,
        calendar: Calendar = .current
    ) {
        self.health = health
        self.days = days
        self.fixedNow = fixedNow
        self.now = fixedNow ?? Date()
        self.fileURL = fileURL
        self.needsPermission = needsPermission
        self.calendar = calendar
    }

    // MARK: Derived state

    var hour: Int { calendar.component(.hour, from: now) }
    var isDaytime: Bool { DayClock.isDaytime(hour: hour) }
    var todayKey: String { DayClock.dayKey(for: now, calendar: calendar) }
    var today: DayRecord? { days.first { $0.dayKey == todayKey } }

    var window: AppWindow {
        DayClock.window(at: now, calendar: calendar, betsComplete: today?.isComplete ?? false)
    }

    /// An earlier day with bets but no results yet (the night was skipped).
    var pending: DayRecord? {
        Recovery.pending(in: days, todayKey: todayKey, todayStart: DayClock.dayStart(for: now, calendar: calendar))
    }

    var recovered: DayRecord? {
        guard let key = recoveredKey else { return nil }
        return days.first { $0.dayKey == key }
    }

    private var isDemo: Bool { fixedNow != nil }

    var score: Int? { Calibration.score(days) }
    var kasa: Int { Calibration.kasa(days) }
    var streak: Int { Calibration.streak(days) }
    var recentNets: [Int] { Calibration.recentNets(days) }
    var trust: Int? { Calibration.trust(days) }
    var secondsUntilNight: Int { DayClock.secondsUntilNight(from: now, calendar: calendar) }

    // MARK: Lifecycle

    func start() async {
        prepareToday()
        await settleIfNeeded()
        // Drops a previously repeating 22:00 reminder when today has nothing to report.
        if !isDemo, UserDefaults.standard.bool(forKey: Self.notificationKey) {
            await Notifier.sync(day: today, now: now, calendar: calendar, requestPermission: false)
        }
    }

    /// Called once a second by the root view.
    func tick(_ date: Date) {
        guard fixedNow == nil else { return }
        now = date
        prepareToday()
        if needsSettling {
            Task { await settleIfNeeded() }
        }
    }

    func grantPermission() async {
        await health.requestAccess()
        UserDefaults.standard.set(true, forKey: Self.permissionKey)
        needsPermission = false
    }

    // MARK: Morning

    /// Deals today's deck the first time the morning window is seen.
    private func prepareToday() {
        guard window == .morning, today == nil else { return }
        let dayStart = DayClock.dayStart(for: now, calendar: calendar)
        let record = DayRecord(
            dayKey: todayKey,
            dayStart: dayStart,
            questions: Deck.build(dayIndex: Self.dayIndex(for: dayStart, calendar: calendar), days: days)
        )
        days.append(record)
        save()
    }

    func placeBet(on question: Question, answerYes: Bool, tier: WeightTier) {
        guard let index = days.firstIndex(where: { $0.dayKey == todayKey }) else { return }
        guard !days[index].bets.contains(where: { $0.id == question.id }) else { return }
        days[index].bets.append(Bet(question: question, answerYes: answerYes, confidence: tier.confidence))
        save()

        // Ask once, after the first full set of bets. Every later full set only refreshes 22:00.
        guard days[index].isComplete, !isDemo else { return }
        let ask = !UserDefaults.standard.bool(forKey: Self.notificationKey)
        if ask { UserDefaults.standard.set(true, forKey: Self.notificationKey) }
        let day = days[index]
        let moment = now
        let activeCalendar = calendar
        Task { await Notifier.sync(day: day, now: moment, calendar: activeCalendar, requestPermission: ask) }
    }

    // MARK: Night

    /// Blind report for one bet of the given day: "it happened" / "it did not".
    func report(dayKey: String, betID: String, happened: Bool) {
        guard let dayIndex = days.firstIndex(where: { $0.dayKey == dayKey }) else { return }
        guard let betIndex = days[dayIndex].bets.firstIndex(where: { $0.id == betID }) else { return }
        days[dayIndex].bets[betIndex].claim = happened
        save()
        if needsSettling {
            Task { await settleIfNeeded() }
        }
        // Reporting the last card means 22:00 no longer has anything to ask.
        if !isDemo, UserDefaults.standard.bool(forKey: Self.notificationKey) {
            let day = today
            let moment = now
            let activeCalendar = calendar
            Task { await Notifier.sync(day: day, now: moment, calendar: activeCalendar, requestPermission: false) }
        }
    }

    /// Leaves the results of a recovered day and returns to the current window.
    func finishRecovery() {
        recoveredKey = nil
    }

    /// The day waiting to be settled: a skipped night first, otherwise tonight.
    private var settleTarget: DayRecord? {
        if let record = pending, record.isReported { return record }
        if window == .night, let record = today, record.isReported, !record.isResolved { return record }
        return nil
    }

    private var needsSettling: Bool { settleTarget != nil && !isSettling }

    /// Once every card is reported, measured bets are settled against the phone, the rest against the report.
    private func settleIfNeeded() async {
        guard needsSettling, let record = settleTarget else { return }
        isSettling = true
        defer { isSettling = false }

        let end = calendar.date(byAdding: .day, value: 1, to: record.dayStart) ?? record.dayStart
        var settled: [Bet] = []
        for bet in record.bets {
            if let metric = bet.question.metric {
                // nil is an empty or unreadable measurement, not a zero.
                let reading = await health.total(metric, from: record.dayStart, to: end)
                settled.append(bet.settled(reading: reading))
            } else {
                settled.append(bet.settled(actual: nil))
            }
        }

        guard let index = days.firstIndex(where: { $0.dayKey == record.dayKey }) else { return }
        days[index].bets = settled
        if record.dayKey != todayKey {
            recoveredKey = record.dayKey
        }
        save()
    }

    // MARK: Persistence

    static func dayIndex(for dayStart: Date, calendar: Calendar) -> Int {
        let reference = Date(timeIntervalSinceReferenceDate: 0)
        return calendar.dateComponents([.day], from: reference, to: dayStart).day ?? 0
    }

    private func save() {
        guard let fileURL = fileURL else { return }
        do {
            let data = try JSONEncoder().encode(days)
            try data.write(to: fileURL, options: .atomic)
        } catch {
            print("PRIOR: could not save days: \(error)")
        }
    }

    private static func load(from url: URL) -> [DayRecord] {
        guard let data = try? Data(contentsOf: url) else { return [] }
        return (try? JSONDecoder().decode([DayRecord].self, from: data)) ?? []
    }

    /// Real store, or a frozen demo store when launched with `-demoState morning|locked|report|night`.
    static func make() -> AppStore {
        let defaults = UserDefaults.standard
        if let state = defaults.string(forKey: "demoState") {
            return DemoData.store(state: state)
        }

        let manager = FileManager.default
        let folder = (try? manager.url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true))
            ?? manager.temporaryDirectory
        let url = folder.appendingPathComponent("prior-days.json")

        let provider: HealthProvider = HealthKitProvider.isAvailable ? HealthKitProvider() : MockHealthProvider()
        return AppStore(
            health: provider,
            days: load(from: url),
            fileURL: url,
            needsPermission: !defaults.bool(forKey: permissionKey)
        )
    }
}
