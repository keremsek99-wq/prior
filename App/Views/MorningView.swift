import SwiftUI
import PriorCore

/// Morning window: one card at a time. Swipe right for yes, left for no; the further, the surer.
struct MorningView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.palette) private var palette

    var body: some View {
        if let record = store.today, let question = record.nextQuestion {
            VStack(spacing: Space.s4) {
                HStack {
                    Text("Sabah bahisleri")
                        .font(PriorFont.label)
                        .foregroundStyle(palette.ink)
                    Spacer()
                    HStack(spacing: Space.s1) {
                        ForEach(0..<record.questions.count, id: \.self) { index in
                            Capsule()
                                .fill(index <= record.bets.count ? palette.ink : palette.hairline)
                                .frame(width: 24, height: 4)
                        }
                    }
                }
                .frame(height: 44)

                SwipeCard(graded: true) { right, tier in
                    store.placeBet(on: question, answerYes: right, tier: tier)
                } content: { tier, right in
                    BetCardFace(question: question, tier: tier, right: right)
                }
                .id(question.id)
                .accessibilityElement(children: .combine)
                .accessibilityActions {
                    ForEach(WeightTier.allCases, id: \.self) { tier in
                        Button("Evet, yüzde \(tier.confidence)") {
                            store.placeBet(on: question, answerYes: true, tier: tier)
                        }
                        Button("Hayır, yüzde \(tier.confidence)") {
                            store.placeBet(on: question, answerYes: false, tier: tier)
                        }
                    }
                }

                HStack {
                    Text("← Hayır")
                    Spacer()
                    Text("uzağa kaydır = daha emin")
                    Spacer()
                    Text("Evet →")
                }
                .font(PriorFont.data)
                .foregroundStyle(palette.muted)
                .frame(height: 44)

                if store.doubleAvailable {
                    Button(store.doubleArmed ? "Çift açık" : "Bu haftanın çiftesi") {
                        store.toggleWeeklyDouble()
                    }
                    .font(PriorFont.label)
                    .foregroundStyle(palette.ink)
                    .frame(maxWidth: .infinity, minHeight: 44)
                } else {
                    Text("Bu haftanın çiftesi kullanıldı.")
                        .font(PriorFont.caption)
                        .foregroundStyle(palette.muted)
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s4)
        }
    }
}

/// The card face while it is being dragged: it gets heavier (darker) as confidence grows.
struct BetCardFace: View {
    let question: Question
    let tier: WeightTier?
    let right: Bool
    @Environment(\.palette) private var palette

    private var caption: String {
        switch tier {
        case .none: return "Kartı sağa ya da sola kaydır."
        case .some(.w50): return "Emin değilsin. Yanılırsan az kaybedersin."
        case .some(.w70): return "Oldukça eminsin."
        case .some(.w85): return "Çok eminsin. Yanılırsan pahalı."
        case .some(.w99): return "Neredeyse kesin. Yanılırsan çok pahalı."
        }
    }

    var body: some View {
        let background = tier.map { palette.card($0) } ?? palette.surface
        let foreground = tier.map { palette.onCard($0) } ?? palette.ink

        VStack(alignment: .leading, spacing: Space.s2) {
            Text(question.text)
                .font(PriorFont.title)
            Spacer(minLength: Space.s4)
            if let tier = tier {
                Text(right ? "Evet" : "Hayır")
                    .font(PriorFont.title)
                Text(Format.percent(tier.confidence))
                    .font(PriorFont.display)
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
            }
            Text(caption)
                .font(PriorFont.caption)
        }
        .foregroundStyle(foreground)
        .padding(Space.s6)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(RoundedRectangle(cornerRadius: Radius.card, style: .continuous).fill(background))
        .overlay(
            RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                .strokeBorder(palette.hairline, lineWidth: tier == nil ? 1 : 0)
        )
        .animation(.easeOut(duration: 0.2), value: tier)
    }
}
