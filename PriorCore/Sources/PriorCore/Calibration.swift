import Foundation

public enum CalibrationType: String, Sendable {
    /// Overconfident.
    case kumarbaz
    /// Calibrated.
    case kahin
    /// Underconfident.
    case temkinli

    public var title: String {
        switch self {
        case .kumarbaz: return "Kumarbaz"
        case .kahin: return "Kâhin"
        case .temkinli: return "Temkinli"
        }
    }
}

public struct CategoryCalibration: Equatable, Sendable {
    public let category: Category
    public let bets: Int
    /// Average stated confidence, 50...99.
    public let confidence: Int
    /// Share of bets that hit, 0...100.
    public let hitRate: Int
    public let type: CalibrationType
}

/// Which bets a statistic is built from.
public enum BetSource: Sendable {
    /// Everything, including self-reported outcomes. For the user's own eyes.
    case all
    /// Only bets the phone settled. Anything shown to other people uses this.
    case measured
}

public enum Calibration {
    public static let scoreWindowDays = 30
    public static let minimumBetsForType = 10
    public static let typeGap = 10
    public static let minimumClaimsForTrust = 5

    private static func settledDays(_ days: [DayRecord]) -> [DayRecord] {
        days.filter { $0.isResolved }.sorted { $0.dayKey < $1.dayKey }
    }

    private static func recentBets(_ days: [DayRecord], source: BetSource) -> [Bet] {
        settledDays(days).suffix(scoreWindowDays).flatMap { $0.bets }.filter { bet in
            // A missing reading is closed, but it is not an outcome and not a trust check.
            guard let result = bet.result, !result.unmeasured else { return false }
            switch source {
            case .all: return true
            case .measured: return bet.question.isMeasured
            }
        }
    }

    /// Running total of nightly points. Never drops below zero.
    public static func kasa(_ days: [DayRecord]) -> Int {
        settledDays(days).reduce(0) { max(0, $0 + $1.net) }
    }

    /// Consecutive nights closed in the plus. One non-positive night per seven counted nights is forgiven.
    public static func streak(_ days: [DayRecord]) -> Int {
        var count = 0
        var sincePass = 7
        for day in settledDays(days).reversed() {
            if day.net > 0 {
                count += 1
                sincePass += 1
            } else if sincePass >= 7 {
                sincePass = 0
            } else {
                break
            }
        }
        return count
    }

    /// Self-knowledge score, 0...100, from the Brier score of the last 30 settled days.
    /// Always answering 50% gives 0; perfect certainty that is always right gives 100.
    public static func score(_ days: [DayRecord], source: BetSource = .all) -> Int? {
        let bets = recentBets(days, source: source)
        guard !bets.isEmpty else { return nil }
        var total = 0.0
        for bet in bets {
            let p = Double(bet.confidence) / 100
            let error = (bet.result?.hit == true ? 1.0 : 0.0) - p
            total += error * error
        }
        let brier = total / Double(bets.count)
        let value = 100 * (1 - brier / 0.25)
        return min(100, max(0, Int(value.rounded())))
    }

    public static func calibration(for category: Category, days: [DayRecord], source: BetSource = .all) -> CategoryCalibration? {
        let bets = recentBets(days, source: source).filter { $0.question.category == category }
        guard bets.count >= minimumBetsForType else { return nil }
        let confidenceSum = bets.reduce(0) { $0 + $1.confidence }
        let hits = bets.filter { $0.result?.hit == true }.count
        let confidence = Int((Double(confidenceSum) / Double(bets.count)).rounded())
        let hitRate = Int((Double(hits) / Double(bets.count) * 100).rounded())
        let gap = confidence - hitRate
        let type: CalibrationType = gap > typeGap ? .kumarbaz : (gap < -typeGap ? .temkinli : .kahin)
        return CategoryCalibration(category: category, bets: bets.count, confidence: confidence, hitRate: hitRate, type: type)
    }

    /// How often the user's blind night report agreed with what the phone measured, 0...100.
    /// This is the honesty anchor for self-reported answers: nil until there are enough checks.
    public static func trust(_ days: [DayRecord]) -> Int? {
        let checks = recentBets(days, source: .measured).compactMap { $0.result?.claimMatched }
        guard checks.count >= minimumClaimsForTrust else { return nil }
        let matched = checks.filter { $0 }.count
        return Int((Double(matched) / Double(checks.count) * 100).rounded())
    }

    /// Net points of the last `count` settled nights, oldest first.
    public static func recentNets(_ days: [DayRecord], count: Int = 7) -> [Int] {
        Array(settledDays(days).suffix(count)).map { $0.net }
    }
}
