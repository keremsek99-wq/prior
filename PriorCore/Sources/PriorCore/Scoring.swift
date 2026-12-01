import Foundation

/// Card weight: the only "colour scale" in the app.
public enum WeightTier: Int, Codable, CaseIterable, Sendable {
    case w50, w70, w85, w99

    public init(confidence: Int) {
        switch Scoring.clamp(confidence) {
        case ..<65: self = .w50
        case ..<80: self = .w70
        case ..<95: self = .w85
        default: self = .w99
        }
    }

    /// The confidence a swipe commits when it stops in this tier.
    public var confidence: Int {
        switch self {
        case .w50: return 55
        case .w70: return 70
        case .w85: return 85
        case .w99: return 97
        }
    }
}

/// Maps how far a card has been dragged to a confidence tier.
/// Direction is the answer; distance is how sure you are.
public enum SwipeReading {
    /// `progress` is |horizontal drag| / card width. Below the first threshold the card snaps back.
    public static func tier(progress: Double) -> WeightTier? {
        switch abs(progress) {
        case ..<0.12: return nil
        case ..<0.28: return .w50
        case ..<0.44: return .w70
        case ..<0.60: return .w85
        default: return .w99
        }
    }
}

public enum Scoring {
    public static let minConfidence = 50
    public static let maxConfidence = 99

    public static func clamp(_ confidence: Int) -> Int {
        min(max(confidence, minConfidence), maxConfidence)
    }

    /// points = 100 × (1 − (outcome − p)² / 0.25)
    /// 50% is risk free and worthless; being sure and wrong costs more than being sure and right earns.
    public static func points(confidence: Int, hit: Bool, doubled: Bool = false) -> Int {
        let p = Double(clamp(confidence)) / 100
        let outcome: Double = hit ? 1 : 0
        let error = outcome - p
        let raw = 100 * (1 - (error * error) / 0.25)
        let value = Int(raw.rounded())
        return doubled ? value * 2 : value
    }
}
