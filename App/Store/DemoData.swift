import Foundation
import PriorCore

/// Frozen sample data so each state of the app can be opened directly (used by CI screenshots).
@MainActor
enum DemoData {
    static func store(state: String) -> AppStore {
        let calendar = Calendar.current
        let clock: (hour: Int, minute: Int)
        switch state {
        case "locked": clock = (15, 46)
        case "report", "night": clock = (22, 4)
        default: clock = (7, 30)
        }
        let now = calendar.date(bySettingHour: clock.hour, minute: clock.minute, second: 0, of: Date()) ?? Date()
        let todayStart = DayClock.dayStart(for: now, calendar: calendar)
        let health = MockHealthProvider()

        var days: [DayRecord] = []
        for back in stride(from: 9, through: 1, by: -1) {
            guard let dayStart = calendar.date(byAdding: .day, value: -back, to: todayStart) else { continue }
            // "recover": yesterday's bets were placed but the night was skipped.
            let phase: Phase = (state == "recover" && back == 1) ? .bet : .settled
            days.append(record(dayStart: dayStart, seed: back, phase: phase, days: days, calendar: calendar, health: health))
        }

        switch state {
        case "locked":
            days.append(record(dayStart: todayStart, seed: 0, phase: .bet, days: days, calendar: calendar, health: health))
        case "report":
            days.append(record(dayStart: todayStart, seed: 0, phase: .bet, days: days, calendar: calendar, health: health))
        case "night":
            days.append(record(dayStart: todayStart, seed: 0, phase: .settled, days: days, calendar: calendar, health: health))
        default:
            break
        }

        return AppStore(health: health, days: days, fixedNow: now, calendar: calendar)
    }

    private enum Phase { case bet, settled }

    private static func record(
        dayStart: Date,
        seed: Int,
        phase: Phase,
        days: [DayRecord],
        calendar: Calendar,
        health: MockHealthProvider
    ) -> DayRecord {
        let questions = Deck.build(dayIndex: AppStore.dayIndex(for: dayStart, calendar: calendar), days: days)
        let tiers = WeightTier.allCases
        var bets: [Bet] = []

        for (offset, question) in questions.enumerated() {
            var tier = tiers[(seed + offset) % tiers.count]
            var answerYes = (seed + offset) % 3 != 0
            var claim: Bool? = nil
            var actual: Double? = nil

            if phase == .settled {
                // The sample user is right about three bets in four, and less sure when wrong.
                let right = (seed + offset) % 4 != 0
                if !right { tier = seed % 2 == 0 ? .w50 : .w70 }

                let happened: Bool
                if let metric = question.metric, let threshold = question.threshold {
                    // Past days wander around the threshold; today uses the mock provider's values.
                    let factor = 0.6 + 0.1 * Double((seed * 3 + offset) % 9)
                    let value = seed == 0 ? (health.values[metric] ?? 0) : threshold * factor
                    actual = value
                    happened = value >= threshold
                    // Every fourth day the report is rosier than the measurement.
                    claim = seed % 4 == 0 ? true : happened
                } else {
                    happened = (seed + 2 * offset) % 5 != 0
                    claim = happened
                }
                answerYes = right ? happened : !happened
            }

            var bet = Bet(question: question, answerYes: answerYes, confidence: tier.confidence, claim: claim)
            if phase == .settled {
                bet = bet.settled(actual: actual)
            }
            bets.append(bet)
        }

        let key = DayClock.dayKey(for: calendar.date(byAdding: .hour, value: 12, to: dayStart) ?? dayStart, calendar: calendar)
        return DayRecord(dayKey: key, dayStart: dayStart, questions: questions, bets: bets)
    }
}
