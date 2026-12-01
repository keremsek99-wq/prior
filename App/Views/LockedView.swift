import SwiftUI
import PriorCore

/// Between the two windows there is nothing to do, on purpose.
struct LockedView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.palette) private var palette

    private func barHeight(_ tier: WeightTier) -> CGFloat {
        switch tier {
        case .w50: return 40
        case .w70: return 64
        case .w85: return 88
        case .w99: return 112
        }
    }

    var body: some View {
        let bets = store.today?.bets ?? []
        VStack(alignment: .leading, spacing: 0) {
            Spacer()
            if bets.isEmpty {
                Text("Bugün bahis yok.")
                    .font(PriorFont.title)
                    .foregroundStyle(palette.ink)
                Text("Bahis penceresi 07:00 ile 12:00 arasında açık.")
                    .font(PriorFont.body)
                    .foregroundStyle(palette.muted)
                    .padding(.top, Space.s2)
            } else {
                HStack(alignment: .bottom, spacing: Space.s2) {
                    ForEach(bets) { bet in
                        RoundedRectangle(cornerRadius: Radius.sm, style: .continuous)
                            .fill(palette.card(bet.tier))
                            .frame(width: 48, height: barHeight(bet.tier))
                    }
                }
                .frame(height: 112, alignment: .bottom)
                .accessibilityHidden(true)

                Text("Bahisler kapandı.")
                    .font(PriorFont.title)
                    .foregroundStyle(palette.ink)
                    .padding(.top, Space.s10)
                Text("Sonuçlar 22:00'de. O zamana kadar burada yapacak bir şey yok.")
                    .font(PriorFont.body)
                    .foregroundStyle(palette.muted)
                    .padding(.top, Space.s2)
                if bets.contains(where: \.doubled) {
                    Text("Bir kart bu haftanın çiftesi.")
                        .font(PriorFont.caption)
                        .foregroundStyle(palette.ink)
                        .padding(.top, Space.s2)
                }
                Text(DayClock.clockString(seconds: store.secondsUntilNight))
                    .font(PriorFont.data)
                    .foregroundStyle(palette.ink)
                    .padding(.top, Space.s6)
            }
            Spacer()
            KasaView()
        }
        .padding(Space.s6)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
