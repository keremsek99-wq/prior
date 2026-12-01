import XCTest
@testable import PriorCore

final class PriorCoreTests: XCTestCase {
    private var calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }()

    private func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute))!
    }

    /// A settled day with one measured steps bet (threshold 100).
    private func day(_ index: Int, confidence: Int, hit: Bool, claim: Bool? = nil) -> DayRecord {
        let question = Question.measured(.steps, threshold: 100)
        let bet = Bet(question: question, answerYes: true, confidence: confidence, claim: claim)
            .settled(actual: hit ? 150 : 50)
        return DayRecord(
            dayKey: String(format: "2026-01-%02d", index),
            dayStart: date(2026, 1, index, 0),
            questions: [question],
            bets: [bet]
        )
    }

    /// A settled day with one self-reported bet.
    private func selfDay(_ index: Int, confidence: Int, hit: Bool) -> DayRecord {
        let question = QuestionBank.all[0]
        let bet = Bet(question: question, answerYes: true, confidence: confidence, claim: hit).settled(actual: nil)
        return DayRecord(
            dayKey: String(format: "2026-02-%02d", index),
            dayStart: date(2026, 2, index, 0),
            questions: [question],
            bets: [bet]
        )
    }

    // MARK: Scoring

    func testPointsTable() {
        let table: [(Int, Int, Int)] = [
            (50, 0, 0), (60, 36, -44), (70, 64, -96), (80, 84, -156), (90, 96, -224), (99, 100, -292)
        ]
        for (confidence, win, loss) in table {
            XCTAssertEqual(Scoring.points(confidence: confidence, hit: true), win, "hit at \(confidence)")
            XCTAssertEqual(Scoring.points(confidence: confidence, hit: false), loss, "miss at \(confidence)")
        }
    }

    func testDoubledAndClamp() {
        XCTAssertEqual(Scoring.points(confidence: 70, hit: true, doubled: true), 128)
        XCTAssertEqual(Scoring.points(confidence: 90, hit: false, doubled: true), -448)
        XCTAssertEqual(Scoring.points(confidence: 10, hit: false), 0)
        XCTAssertEqual(Scoring.points(confidence: 100, hit: true), 100)
    }

    func testWeightTiers() {
        XCTAssertEqual(WeightTier(confidence: 50), .w50)
        XCTAssertEqual(WeightTier(confidence: 64), .w50)
        XCTAssertEqual(WeightTier(confidence: 65), .w70)
        XCTAssertEqual(WeightTier(confidence: 79), .w70)
        XCTAssertEqual(WeightTier(confidence: 80), .w85)
        XCTAssertEqual(WeightTier(confidence: 94), .w85)
        XCTAssertEqual(WeightTier(confidence: 95), .w99)
        XCTAssertEqual(WeightTier(confidence: 99), .w99)
    }

    func testMeasuredBetSettlement() {
        let question = Question.measured(.steps, threshold: 8000)
        let yesHit = Bet(question: question, answerYes: true, confidence: 70).settled(actual: 9104)
        XCTAssertEqual(yesHit.result?.hit, true)
        XCTAssertEqual(yesHit.result?.points, 64)
        XCTAssertEqual(yesHit.result?.actual, 9104)
        XCTAssertNil(yesHit.result?.claimMatched)

        let noHit = Bet(question: question, answerYes: false, confidence: 90).settled(actual: 3000)
        XCTAssertEqual(noHit.result?.hit, true)
        XCTAssertEqual(noHit.result?.points, 96)

        let yesMiss = Bet(question: question, answerYes: true, confidence: 90).settled(actual: 7999)
        XCTAssertEqual(yesMiss.result?.hit, false)
        XCTAssertEqual(yesMiss.result?.points, -224)

        let exact = Bet(question: question, answerYes: true, confidence: 60).settled(actual: 8000)
        XCTAssertEqual(exact.result?.hit, true)

        // Without a measurement a measured bet stays open, whatever the user claims.
        let open = Bet(question: question, answerYes: true, confidence: 70, claim: true).settled(actual: nil)
        XCTAssertNil(open.result)
    }

    func testClaimNeverChangesAMeasuredResult() {
        let question = Question.measured(.steps, threshold: 8000)
        // Bet yes, claimed "it happened", phone says it did not: scored as a miss, claim flagged.
        let bet = Bet(question: question, answerYes: true, confidence: 85, claim: true).settled(actual: 7412)
        XCTAssertEqual(bet.result?.happened, false)
        XCTAssertEqual(bet.result?.hit, false)
        XCTAssertEqual(bet.result?.points, -189)
        XCTAssertEqual(bet.result?.claimMatched, false)

        let honest = Bet(question: question, answerYes: true, confidence: 85, claim: false).settled(actual: 7412)
        XCTAssertEqual(honest.result?.claimMatched, true)
        XCTAssertEqual(honest.result?.points, -189)
    }

    func testSelfReportedBetSettlement() {
        let question = QuestionBank.all[0]
        let waiting = Bet(question: question, answerYes: false, confidence: 70).settled(actual: nil)
        XCTAssertNil(waiting.result)

        let hit = Bet(question: question, answerYes: false, confidence: 70, claim: false).settled(actual: nil)
        XCTAssertEqual(hit.result?.hit, true)
        XCTAssertEqual(hit.result?.points, 64)
        XCTAssertNil(hit.result?.actual)
        XCTAssertNil(hit.result?.claimMatched)

        let miss = Bet(question: question, answerYes: false, confidence: 97, claim: true).settled(actual: nil)
        XCTAssertEqual(miss.result?.hit, false)
        XCTAssertEqual(miss.result?.points, -276)
    }

    func testSwipeReading() {
        XCTAssertNil(SwipeReading.tier(progress: 0.05))
        XCTAssertEqual(SwipeReading.tier(progress: 0.12), .w50)
        XCTAssertEqual(SwipeReading.tier(progress: -0.3), .w70)
        XCTAssertEqual(SwipeReading.tier(progress: 0.5), .w85)
        XCTAssertEqual(SwipeReading.tier(progress: -0.9), .w99)
        XCTAssertEqual(WeightTier.allCases.map { $0.confidence }, [55, 70, 85, 97])
        for tier in WeightTier.allCases {
            XCTAssertEqual(WeightTier(confidence: tier.confidence), tier)
        }
    }

    // MARK: Format

    func testFormat() {
        XCTAssertEqual(Format.grouped(9104), "9.104")
        XCTAssertEqual(Format.grouped(1234567), "1.234.567")
        XCTAssertEqual(Format.grouped(42), "42")
        XCTAssertEqual(Format.decimal(4), "4")
        XCTAssertEqual(Format.decimal(4.5), "4,5")
        XCTAssertEqual(Format.signed(64), "+64")
        XCTAssertEqual(Format.signed(-224), "\u{2212}224")
        XCTAssertEqual(Format.signed(0), "0")
        XCTAssertEqual(Format.percent(85), "%85")
    }

    // MARK: Clock

    func testWindows() {
        XCTAssertEqual(DayClock.window(hour: 7, betsComplete: false), .morning)
        XCTAssertEqual(DayClock.window(hour: 7, betsComplete: true), .locked)
        XCTAssertEqual(DayClock.window(hour: 11, betsComplete: false), .morning)
        XCTAssertEqual(DayClock.window(hour: 12, betsComplete: false), .locked)
        XCTAssertEqual(DayClock.window(hour: 21, betsComplete: true), .locked)
        XCTAssertEqual(DayClock.window(hour: 22, betsComplete: true), .night)
        XCTAssertEqual(DayClock.window(hour: 2, betsComplete: false), .night)
        XCTAssertEqual(DayClock.window(hour: 6, betsComplete: true), .night)
    }

    func testDayKeyRollsOverAtSeven() {
        XCTAssertEqual(DayClock.dayKey(for: date(2026, 3, 10, 22, 4), calendar: calendar), "2026-03-10")
        XCTAssertEqual(DayClock.dayKey(for: date(2026, 3, 11, 0, 30), calendar: calendar), "2026-03-10")
        XCTAssertEqual(DayClock.dayKey(for: date(2026, 3, 11, 6, 59), calendar: calendar), "2026-03-10")
        XCTAssertEqual(DayClock.dayKey(for: date(2026, 3, 11, 7, 0), calendar: calendar), "2026-03-11")
        XCTAssertEqual(DayClock.dayKey(for: date(2026, 3, 1, 3, 0), calendar: calendar), "2026-02-28")
    }

    func testCountdown() {
        XCTAssertEqual(DayClock.secondsUntilNight(from: date(2026, 3, 10, 15, 46), calendar: calendar), 6 * 3600 + 14 * 60)
        XCTAssertEqual(DayClock.secondsUntilNight(from: date(2026, 3, 10, 23, 0), calendar: calendar), 0)
        XCTAssertEqual(DayClock.clockString(seconds: 22449), "06:14:09")
    }

    func testTheme() {
        XCTAssertTrue(DayClock.isDaytime(hour: 7))
        XCTAssertTrue(DayClock.isDaytime(hour: 21))
        XCTAssertFalse(DayClock.isDaytime(hour: 22))
        XCTAssertFalse(DayClock.isDaytime(hour: 6))
    }

    // MARK: Deck

    func testThresholdUsesDefaultWithoutHistory() {
        XCTAssertEqual(Deck.threshold(for: .steps, history: []), 8000)
        XCTAssertEqual(Deck.threshold(for: .steps, history: [1, 2, 3, 4]), 8000)
    }

    func testThresholdIsSteppedMedian() {
        XCTAssertEqual(Deck.threshold(for: .steps, history: [4000, 6100, 7300, 9000, 12000]), 7500)
        XCTAssertEqual(Deck.threshold(for: .steps, history: [4000, 6000, 7000, 9000, 12000, 13000]), 8000)
        XCTAssertEqual(Deck.threshold(for: .distanceKm, history: [0, 0, 0.1, 0.1, 0.2]), 0.5)
        XCTAssertEqual(Deck.threshold(for: .exerciseMinutes, history: [10, 22, 31, 40, 60]), 30)
    }

    func testRecapForYesterday() {
        let question = Question.measured(.steps, threshold: 8000)
        XCTAssertEqual(question.recap(yesterday: false), "Bugün 8.000 adımı geçtin mi?")
        XCTAssertEqual(question.recap(yesterday: true), "Dün 8.000 adımı geçtin mi?")
        XCTAssertTrue(QuestionBank.all.allSatisfy { $0.recap(yesterday: true).hasPrefix("Dün ") })
    }

    func testBankIsWellFormed() {
        let ids = QuestionBank.all.map { $0.id }
        XCTAssertEqual(Set(ids).count, ids.count)
        XCTAssertTrue(QuestionBank.all.allSatisfy { !$0.isMeasured && $0.text.hasSuffix("?") && $0.recap.hasSuffix("?") })
        XCTAssertGreaterThanOrEqual(Set(QuestionBank.all.map { $0.category }).count, 3)
    }

    func testDeckShape() {
        for index in 0..<40 {
            let deck = Deck.build(dayIndex: index, days: [])
            XCTAssertEqual(deck.count, 5, "day \(index)")
            XCTAssertEqual(Set(deck.map { $0.id }).count, 5, "day \(index)")
            XCTAssertEqual(deck.filter { $0.isMeasured }.count, 2, "day \(index)")
            let selfCategories = deck.filter { !$0.isMeasured }.map { $0.category }
            XCTAssertEqual(Set(selfCategories).count, 3, "day \(index)")
        }
    }

    func testDeckIsDeterministicAndRotates() {
        XCTAssertEqual(Deck.build(dayIndex: 12, days: []), Deck.build(dayIndex: 12, days: []))
        XCTAssertNotEqual(
            Deck.build(dayIndex: 12, days: []).map { $0.id },
            Deck.build(dayIndex: 13, days: []).map { $0.id }
        )
    }

    func testDeckAvoidsRecentQuestions() {
        let yesterdayDeck = Deck.build(dayIndex: 3, days: [])
        let yesterday = DayRecord(dayKey: "2026-01-03", dayStart: date(2026, 1, 3, 0), questions: yesterdayDeck)
        // Same index on purpose: without the rule the two decks would be identical.
        let today = Deck.build(dayIndex: 3, days: [yesterday])
        let repeated = Set(today.filter { !$0.isMeasured }.map { $0.id })
            .intersection(yesterdayDeck.filter { !$0.isMeasured }.map { $0.id })
        XCTAssertTrue(repeated.isEmpty)
    }

    // MARK: Calibration

    func testKasaNeverGoesBelowZero() {
        let days = [day(1, confidence: 90, hit: false), day(2, confidence: 70, hit: true)]
        XCTAssertEqual(Calibration.kasa(days), 64)
        XCTAssertEqual(Calibration.kasa([day(1, confidence: 70, hit: true), day(2, confidence: 60, hit: false)]), 20)
        XCTAssertEqual(Calibration.kasa([]), 0)
    }

    func testStreakForgivesOneNight() {
        let days = [
            day(1, confidence: 70, hit: false),
            day(2, confidence: 70, hit: true),
            day(3, confidence: 70, hit: false),
            day(4, confidence: 70, hit: true),
            day(5, confidence: 70, hit: true)
        ]
        // 5 and 4 count, 3 is forgiven, 2 counts, 1 breaks the streak.
        XCTAssertEqual(Calibration.streak(days), 3)
        XCTAssertEqual(Calibration.streak([day(1, confidence: 70, hit: false), day(2, confidence: 70, hit: false)]), 0)
    }

    func testScore() {
        XCTAssertNil(Calibration.score([]))
        XCTAssertEqual(Calibration.score([day(1, confidence: 50, hit: true), day(2, confidence: 50, hit: false)]), 0)
        XCTAssertEqual(Calibration.score([day(1, confidence: 90, hit: true)]), 96)
        XCTAssertEqual(Calibration.score([day(1, confidence: 99, hit: false)]), 0)
    }

    func testCalibrationType() {
        // 10 bets at 90% confidence, 3 hits: overconfident.
        let over = (1...10).map { day($0, confidence: 90, hit: $0 <= 3) }
        XCTAssertEqual(Calibration.calibration(for: .hareket, days: over)?.type, .kumarbaz)
        XCTAssertEqual(Calibration.calibration(for: .hareket, days: over)?.hitRate, 30)

        // 10 bets at 55% confidence, 9 hits: underconfident.
        let under = (1...10).map { day($0, confidence: 55, hit: $0 <= 9) }
        XCTAssertEqual(Calibration.calibration(for: .hareket, days: under)?.type, .temkinli)

        // 10 bets at 70% confidence, 7 hits: calibrated.
        let even = (1...10).map { day($0, confidence: 70, hit: $0 <= 7) }
        XCTAssertEqual(Calibration.calibration(for: .hareket, days: even)?.type, .kahin)

        // Not enough bets, or a metric with none.
        XCTAssertNil(Calibration.calibration(for: .hareket, days: Array(over.prefix(9))))
        XCTAssertNil(Calibration.calibration(for: .para, days: over))
    }

    func testMeasuredSourceIgnoresSelfReports() {
        // Self-reported bets that always "hit" at 97% must not lift the measured score.
        let measured = [day(1, confidence: 85, hit: false), day(2, confidence: 85, hit: false)]
        let flattering = (1...10).map { selfDay($0, confidence: 97, hit: true) }
        let all = measured + flattering
        XCTAssertEqual(Calibration.score(measured, source: .measured), 0)
        XCTAssertEqual(Calibration.score(all, source: .measured), 0)
        XCTAssertGreaterThan(Calibration.score(all, source: .all) ?? 0, 50)
        XCTAssertNil(Calibration.score(flattering, source: .measured))
    }

    func testTrust() {
        // Fewer than five checked claims: no verdict.
        XCTAssertNil(Calibration.trust((1...4).map { day($0, confidence: 70, hit: true, claim: true) }))
        // Bets without a claim are not checks.
        XCTAssertNil(Calibration.trust((1...8).map { day($0, confidence: 70, hit: true) }))
        // Claims "it happened" every night; the phone agrees on 3 of 5.
        let days = (1...5).map { day($0, confidence: 70, hit: $0 <= 3, claim: true) }
        XCTAssertEqual(Calibration.trust(days), 60)
        let honest = (1...5).map { day($0, confidence: 70, hit: $0 <= 3, claim: $0 <= 3) }
        XCTAssertEqual(Calibration.trust(honest), 100)
    }

    func testRecoveryFindsTheLatestUnsettledDay() {
        func unsettled(_ dayOfMonth: Int, bets: Bool) -> DayRecord {
            let questions = Deck.build(dayIndex: dayOfMonth, days: [])
            var record = DayRecord(
                dayKey: String(format: "2026-01-%02d", dayOfMonth),
                dayStart: date(2026, 1, dayOfMonth, 0),
                questions: questions
            )
            if bets {
                record.bets = questions.map { Bet(question: $0, answerYes: true, confidence: 70) }
            }
            return record
        }
        let today = date(2026, 1, 10, 0)

        // Yesterday has bets and no results: recoverable.
        let days = [day(7, confidence: 70, hit: true), unsettled(8, bets: true), unsettled(9, bets: true)]
        XCTAssertEqual(Recovery.pending(in: days, todayKey: "2026-01-10", todayStart: today)?.dayKey, "2026-01-09")

        // Settled days, days without all bets, and today itself are never pending.
        XCTAssertNil(Recovery.pending(in: [day(9, confidence: 70, hit: true)], todayKey: "2026-01-10", todayStart: today))
        XCTAssertNil(Recovery.pending(in: [unsettled(9, bets: false)], todayKey: "2026-01-10", todayStart: today))
        XCTAssertNil(Recovery.pending(in: [unsettled(10, bets: true)], todayKey: "2026-01-10", todayStart: today))

        // Two days back is still allowed, three is too old.
        XCTAssertEqual(Recovery.pending(in: [unsettled(8, bets: true)], todayKey: "2026-01-10", todayStart: today)?.dayKey, "2026-01-08")
        XCTAssertNil(Recovery.pending(in: [unsettled(7, bets: true)], todayKey: "2026-01-10", todayStart: today))
    }

    func testDayRecordProgress() {
        let questions = Deck.build(dayIndex: 0, days: [])
        var record = DayRecord(dayKey: "2026-01-01", dayStart: date(2026, 1, 1, 0), questions: questions)
        XCTAssertEqual(record.nextQuestion, questions[0])
        XCTAssertFalse(record.isComplete)
        for (offset, question) in questions.enumerated() {
            XCTAssertEqual(record.nextQuestion, question)
            record.bets.append(Bet(question: question, answerYes: offset % 2 == 0, confidence: 70))
        }
        XCTAssertTrue(record.isComplete)
        XCTAssertNil(record.nextQuestion)
        XCTAssertFalse(record.isReported)
        XCTAssertEqual(record.nextUnreported?.id, questions[0].id)

        for index in record.bets.indices { record.bets[index].claim = true }
        XCTAssertTrue(record.isReported)
        XCTAssertNil(record.nextUnreported)
        XCTAssertFalse(record.isResolved)

        record.bets = record.bets.map { $0.settled(actual: 1_000_000) }
        XCTAssertTrue(record.isResolved)
    }
}
