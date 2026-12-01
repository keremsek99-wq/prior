import SwiftUI
import PriorCore

/// Running total and the last seven nights. Filled bar: night closed in the plus; outlined: in the minus.
/// Result colours are not used here because the Kasa is also visible during the day.
struct KasaView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.palette) private var palette

    private let half: CGFloat = 40

    private func barHeight(_ net: Int) -> CGFloat {
        let scaled = CGFloat(min(abs(net), 500)) / 500 * half
        return max(4, scaled)
    }

    var body: some View {
        let nets = store.recentNets
        VStack(alignment: .leading, spacing: Space.s2) {
            HStack(alignment: .firstTextBaseline) {
                Text("Kasa")
                    .font(PriorFont.label)
                    .foregroundStyle(palette.ink)
                Text(Format.grouped(store.kasa))
                    .font(PriorFont.title)
                    .foregroundStyle(palette.ink)
                Spacer()
                Text("seri \(store.streak)")
                    .font(PriorFont.data)
                    .foregroundStyle(palette.muted)
            }

            if !nets.isEmpty {
                HStack(spacing: Space.s2) {
                    ForEach(Array(nets.enumerated()), id: \.offset) { pair in
                        let net = pair.element
                        VStack(spacing: 0) {
                            ZStack(alignment: .bottom) {
                                Color.clear
                                if net > 0 {
                                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                                        .fill(palette.ink)
                                        .frame(height: barHeight(net))
                                }
                            }
                            .frame(height: half)
                            ZStack(alignment: .top) {
                                Color.clear
                                if net <= 0 {
                                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                                        .strokeBorder(palette.ink, lineWidth: 2)
                                        .frame(height: barHeight(net))
                                }
                            }
                            .frame(height: half)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .background(Rectangle().fill(palette.hairline).frame(height: 1))
                .accessibilityHidden(true)
            }
        }
    }
}
