import Foundation

/// What the Home Screen and Lock Screen widget shows. Built only from settled rules,
/// so the widget cannot invent a score.
public struct BoardState: Codable, Equatable, Sendable {
    public enum Phase: String, Codable, Sendable {
        case morning, locked, night
    }

    public let phase: Phase
    public let headline: String
    public let detail: String
    public let kasa: Int
    public let streak: Int
    public let score: Int?
    public let isDaytime: Bool

    public init(phase: Phase, headline: String, detail: String, kasa: Int, streak: Int, score: Int?, isDaytime: Bool) {
        self.phase = phase
        self.headline = headline
        self.detail = detail
        self.kasa = kasa
        self.streak = streak
        self.score = score
        self.isDaytime = isDaytime
    }

    public static let placeholder = BoardState(
        phase: .morning,
        headline: "PRIOR",
        detail: "Sabah bahisleri",
        kasa: 0,
        streak: 0,
        score: nil,
        isDaytime: true
    )
}

public enum Board {
    public static func describe(days: [DayRecord], now: Date, calendar: Calendar) -> BoardState {
        let key = DayClock.dayKey(for: now, calendar: calendar)
        let today = days.first { $0.dayKey == key }
        let window = DayClock.window(at: now, calendar: calendar, betsComplete: today?.isComplete ?? false)
        let hour = calendar.component(.hour, from: now)
        let kasa = Calibration.kasa(days)
        let streak = Calibration.streak(days)
        let score = Calibration.score(days)

        let headline: String
        let detail: String
        switch window {
        case .morning:
            let placed = today?.bets.count ?? 0
            let total = today?.questions.count ?? (Deck.measuredPerDay + Deck.selfReportPerDay)
            headline = "Sabah"
            detail = "\(placed)/\(total)"
        case .locked:
            headline = "Kapalı"
            detail = "Sonuç 22:00"
        case .night:
            if let today, today.isComplete, !today.isReported, !today.isResolved {
                headline = "Gece"
                detail = "Rapor bekliyor"
            } else if let score {
                headline = "Skor"
                detail = String(score)
            } else {
                headline = "Gece"
                detail = "Yeni bahis 07:00"
            }
        }

        return BoardState(
            phase: phase(window),
            headline: headline,
            detail: detail,
            kasa: kasa,
            streak: streak,
            score: score,
            isDaytime: DayClock.isDaytime(hour: hour)
        )
    }

    private static func phase(_ window: AppWindow) -> BoardState.Phase {
        switch window {
        case .morning: return .morning
        case .locked: return .locked
        case .night: return .night
        }
    }
}
