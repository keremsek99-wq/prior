import SwiftUI
import PriorCore

/// A card answered by dragging it sideways. Direction is the answer.
/// When `graded`, the distance also sets the confidence tier; otherwise it is a plain yes / no.
struct SwipeCard<Content: View>: View {
    let graded: Bool
    let onCommit: (_ right: Bool, _ tier: WeightTier) -> Void
    let content: (_ tier: WeightTier?, _ right: Bool) -> Content

    init(
        graded: Bool,
        onCommit: @escaping (_ right: Bool, _ tier: WeightTier) -> Void,
        @ViewBuilder content: @escaping (_ tier: WeightTier?, _ right: Bool) -> Content
    ) {
        self.graded = graded
        self.onCommit = onCommit
        self.content = content
    }

    @State private var offset: CGFloat = 0
    @State private var lastTier: WeightTier?
    @State private var isLeaving = false

    /// How far the card moves relative to the drag, and the most it may move while held.
    /// The limit equals the card's inner padding plus most of the screen margin, so text never leaves the screen.
    private static var travel: CGFloat { 0.25 }
    private static var maxTravel: CGFloat { Space.s6 + Space.s2 }

    private func visualOffset(width: CGFloat) -> CGFloat {
        let raw = shown(width: width) * Self.travel
        if isLeaving { return raw }
        return min(max(raw, -Self.maxTravel), Self.maxTravel)
    }

    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            content(reading(width: width), shown(width: width) > 0)
                .frame(width: width, height: geometry.size.height)
                // The card follows the finger at a fraction of the drag, so even the furthest
                // (most confident) swipe keeps the answer and the percentage on screen.
                .offset(x: visualOffset(width: width))
                .rotationEffect(.degrees(width > 0 ? Double(shown(width: width) / width) * 2.5 : 0))
                .gesture(
                    DragGesture()
                        .onChanged { value in
                            guard !isLeaving else { return }
                            offset = value.translation.width
                            let tier = reading(width: width)
                            if tier != lastTier {
                                if let tier = tier { Haptics.tier(tier) }
                                lastTier = tier
                            }
                        }
                        .onEnded { _ in
                            guard !isLeaving else { return }
                            finish(width: width)
                        }
                )
        }
    }

    /// Launch argument `-demoDrag 0.5` shows the card half way through a swipe (for screenshots);
    /// add `-demoLeft YES` to drag it to the left instead.
    private static var demoDrag: CGFloat {
        let amount = CGFloat(UserDefaults.standard.double(forKey: "demoDrag"))
        return UserDefaults.standard.bool(forKey: "demoLeft") ? -amount : amount
    }

    /// Where the card is drawn: the live drag, or the frozen demo position while untouched.
    private func shown(width: CGFloat) -> CGFloat {
        offset != 0 ? offset : width * Self.demoDrag
    }

    private func reading(width: CGFloat) -> WeightTier? {
        guard width > 0 else { return nil }
        let tier = SwipeReading.tier(progress: Double(shown(width: width) / width))
        if graded { return tier }
        // Plain yes / no: needs a deliberate drag, then counts in full.
        guard let tier = tier, tier != .w50 else { return nil }
        return .w99
    }

    private func finish(width: CGFloat) {
        guard let tier = reading(width: width) else {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { offset = 0 }
            lastTier = nil
            return
        }
        let right = offset > 0
        isLeaving = true
        Haptics.commit()
        withAnimation(.easeOut(duration: 0.2)) {
            offset = (right ? 1 : -1) * width * 6
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            onCommit(right, tier)
        }
    }
}
