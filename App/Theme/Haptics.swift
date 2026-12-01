import UIKit
import PriorCore

enum Haptics {
    /// Heavier tier, harder tap.
    static func tier(_ tier: WeightTier) {
        let style: UIImpactFeedbackGenerator.FeedbackStyle
        switch tier {
        case .w50: style = .light
        case .w70: style = .medium
        case .w85: style = .rigid
        case .w99: style = .heavy
        }
        UIImpactFeedbackGenerator(style: style).impactOccurred()
    }

    static func commit() {
        UIImpactFeedbackGenerator(style: .soft).impactOccurred()
    }

    static func result(hit: Bool) {
        UINotificationFeedbackGenerator().notificationOccurred(hit ? .success : .error)
    }
}
