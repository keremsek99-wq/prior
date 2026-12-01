import Foundation

/// What the phone can measure and settle by 22:00 the same day.
public enum Metric: String, Codable, CaseIterable, Sendable {
    case steps
    case exerciseMinutes
    case distanceKm

    /// Used until there is enough history to pick a personal threshold.
    public var defaultThreshold: Double {
        switch self {
        case .steps: return 8000
        case .exerciseMinutes: return 20
        case .distanceKm: return 4
        }
    }

    /// Thresholds are rounded to this step so questions read naturally.
    public var step: Double {
        switch self {
        case .steps: return 500
        case .exerciseMinutes: return 5
        case .distanceKm: return 0.5
        }
    }

    public func describe(_ value: Double) -> String {
        switch self {
        case .steps: return "\(Format.grouped(Int(value))) adım"
        case .exerciseMinutes: return "\(Format.grouped(Int(value))) dk"
        case .distanceKm: return "\(Format.decimal(value)) km"
        }
    }
}

public enum Category: String, Codable, CaseIterable, Sendable {
    case hareket, uyku, beslenme, ekran, sosyal, odak, para

    public var title: String {
        switch self {
        case .hareket: return "Hareket"
        case .uyku: return "Uyku"
        case .beslenme: return "Beslenme"
        case .ekran: return "Ekran"
        case .sosyal: return "Sosyal"
        case .odak: return "Odak"
        case .para: return "Para"
        }
    }
}

public enum QuestionKind: Codable, Equatable, Sendable {
    /// Settled by the phone: "yes" means measured value >= threshold.
    case measured(metric: Metric, threshold: Double)
    /// Settled by what the user reports at night.
    case selfReport
}

public struct Question: Codable, Equatable, Identifiable, Sendable {
    public let id: String
    public let category: Category
    public let kind: QuestionKind
    /// Morning wording, future tense: "Bugün tatlı yer misin?"
    public let text: String
    /// Night wording, past tense: "Bugün tatlı yedin mi?"
    public let recap: String

    public init(id: String, category: Category, kind: QuestionKind = .selfReport, text: String, recap: String) {
        self.id = id
        self.category = category
        self.kind = kind
        self.text = text
        self.recap = recap
    }

    /// Night wording for a day that is closed late: "Bugün ..." becomes "Dün ...".
    public func recap(yesterday: Bool) -> String {
        guard yesterday, recap.hasPrefix("Bugün ") else { return recap }
        return "Dün " + recap.dropFirst("Bugün ".count)
    }

    public var metric: Metric? {
        if case let .measured(metric, _) = kind { return metric }
        return nil
    }

    public var threshold: Double? {
        if case let .measured(_, threshold) = kind { return threshold }
        return nil
    }

    public var isMeasured: Bool { metric != nil }

    public static func measured(_ metric: Metric, threshold: Double) -> Question {
        let text: String
        let recap: String
        switch metric {
        case .steps:
            let n = Format.grouped(Int(threshold))
            text = "Bugün \(n) adımı geçer misin?"
            recap = "Bugün \(n) adımı geçtin mi?"
        case .exerciseMinutes:
            let n = Format.grouped(Int(threshold))
            text = "Bugün en az \(n) dakika egzersiz yapar mısın?"
            recap = "Bugün en az \(n) dakika egzersiz yaptın mı?"
        case .distanceKm:
            let n = Format.decimal(threshold)
            text = "Bugün \(n) km yürür müsün?"
            recap = "Bugün \(n) km yürüdün mü?"
        }
        return Question(
            id: "m.\(metric.rawValue)",
            category: .hareket,
            kind: .measured(metric: metric, threshold: threshold),
            text: text,
            recap: recap
        )
    }
}

public struct BetResult: Codable, Equatable, Sendable {
    /// What actually happened (measured, or as reported).
    /// Meaningless when `unmeasured` is true: there was no outcome to score.
    public let happened: Bool
    /// Measured value; nil for self-reported questions and for a missing reading.
    public let actual: Double?
    public let hit: Bool
    public let points: Int
    /// Measured questions only: did the user's night report agree with the phone?
    /// Nil when the phone had no reading, so the claim is not a trust check.
    public let claimMatched: Bool?
    /// The phone had no reading for a measured bet. The bet is closed and unscored.
    /// A real measurement of zero is not this: that still has `actual == 0` and points.
    public let unmeasured: Bool

    public init(happened: Bool, actual: Double?, hit: Bool, points: Int, claimMatched: Bool?, unmeasured: Bool = false) {
        self.happened = happened
        self.actual = actual
        self.hit = hit
        self.points = points
        self.claimMatched = claimMatched
        self.unmeasured = unmeasured
    }

    private enum CodingKeys: String, CodingKey {
        case happened, actual, hit, points, claimMatched, unmeasured
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        happened = try container.decode(Bool.self, forKey: .happened)
        actual = try container.decodeIfPresent(Double.self, forKey: .actual)
        hit = try container.decode(Bool.self, forKey: .hit)
        points = try container.decode(Int.self, forKey: .points)
        claimMatched = try container.decodeIfPresent(Bool.self, forKey: .claimMatched)
        // Saves from before this flag existed are ordinary scored results.
        unmeasured = try container.decodeIfPresent(Bool.self, forKey: .unmeasured) ?? false
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(happened, forKey: .happened)
        try container.encodeIfPresent(actual, forKey: .actual)
        try container.encode(hit, forKey: .hit)
        try container.encode(points, forKey: .points)
        try container.encodeIfPresent(claimMatched, forKey: .claimMatched)
        try container.encode(unmeasured, forKey: .unmeasured)
    }
}

public struct Bet: Codable, Equatable, Identifiable, Sendable {
    public let question: Question
    public let answerYes: Bool
    /// 50...99
    public let confidence: Int
    public var doubled: Bool
    /// Night report, given blind (before the bet is shown again).
    public var claim: Bool?
    public var result: BetResult?

    public var id: String { question.id }

    public init(question: Question, answerYes: Bool, confidence: Int, doubled: Bool = false, claim: Bool? = nil, result: BetResult? = nil) {
        self.question = question
        self.answerYes = answerYes
        self.confidence = Scoring.clamp(confidence)
        self.doubled = doubled
        self.claim = claim
        self.result = result
    }

    public var tier: WeightTier { WeightTier(confidence: confidence) }

    /// "Evet, %70"
    public var summary: String {
        "\(answerYes ? "Evet" : "Hayır"), \(Format.percent(confidence))"
    }

    /// Settles the bet. Measured questions need the measured value and ignore the claim for scoring;
    /// self-reported questions need the claim. Returns the bet unchanged if it cannot be settled yet.
    /// Passing nil for a measured bet means "not read yet", not "no data".
    public func settled(actual: Double?) -> Bet {
        let happened: Bool
        var matched: Bool? = nil
        var measuredValue: Double? = nil

        switch question.kind {
        case let .measured(_, threshold):
            guard let actual = actual else { return self }
            happened = actual >= threshold
            measuredValue = actual
            if let claim = claim { matched = claim == happened }
        case .selfReport:
            guard let claim = claim else { return self }
            happened = claim
        }

        let hit = happened == answerYes
        var copy = self
        copy.result = BetResult(
            happened: happened,
            actual: measuredValue,
            hit: hit,
            points: Scoring.points(confidence: confidence, hit: hit, doubled: doubled),
            claimMatched: matched
        )
        return copy
    }

    /// Night settlement against one phone reading.
    /// For a measured bet, nil means the phone had no data: the bet closes unmeasured and is not
    /// scored as zero. A reading of 0 is real and scores. Self-reported bets ignore the reading.
    public func settled(reading: Double?) -> Bet {
        guard question.isMeasured else { return settled(actual: nil) }
        guard let reading else {
            var copy = self
            copy.result = BetResult(
                happened: false,
                actual: nil,
                hit: false,
                points: 0,
                claimMatched: nil,
                unmeasured: true
            )
            return copy
        }
        return settled(actual: reading)
    }
}

public struct DayRecord: Codable, Equatable, Identifiable, Sendable {
    /// yyyy-MM-dd of the day the bets belong to.
    public let dayKey: String
    public let dayStart: Date
    public var questions: [Question]
    public var bets: [Bet]

    public var id: String { dayKey }

    public init(dayKey: String, dayStart: Date, questions: [Question], bets: [Bet] = []) {
        self.dayKey = dayKey
        self.dayStart = dayStart
        self.questions = questions
        self.bets = bets
    }

    /// All morning bets placed.
    public var isComplete: Bool { !questions.isEmpty && bets.count >= questions.count }
    /// All night reports given.
    public var isReported: Bool { isComplete && bets.allSatisfy { $0.claim != nil } }
    public var isResolved: Bool { isComplete && bets.allSatisfy { $0.result != nil } }
    /// Points from scored bets. A missing reading adds nothing.
    public var net: Int {
        bets.reduce(0) { partial, bet in
            guard let result = bet.result, !result.unmeasured else { return partial }
            return partial + result.points
        }
    }
    public var hits: Int { bets.filter { $0.result?.hit == true && $0.result?.unmeasured != true }.count }
    /// Bets that were scored. Unmeasured cards are closed but not part of the night's tally.
    public var scoredCount: Int { bets.filter { $0.result.map { !$0.unmeasured } ?? false }.count }

    public var nextQuestion: Question? {
        let answered = Set(bets.map { $0.id })
        return questions.first { !answered.contains($0.id) }
    }

    /// Next bet waiting for its night report.
    public var nextUnreported: Bet? { bets.first { $0.claim == nil } }
}
