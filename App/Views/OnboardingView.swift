import SwiftUI

/// Three short pages before the Health permission screen. Demo launches skip this.
struct OnboardingView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.palette) private var palette
    @State private var page = 0

    private let pages: [(String, String)] = [
        ("Sabah beş kart.", "Sağa evet, sola hayır. Kartı ne kadar uzağa kaydırırsan o kadar emin dersin."),
        ("Gece önce sen söylersin.", "Bahsini sonra görürsün. Adım, egzersiz ve mesafeyi telefon ölçer. Ölçemezse o karta puan yazılmaz."),
        ("Haftada bir kart çift.", "Bir kartı çiftleyebilirsin. Tutar ise iki kat puan, tutmazsa iki kat kayıp.")
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s4) {
            Spacer()
            Text("PRIOR")
                .font(PriorFont.label)
                .foregroundStyle(palette.muted)
            Text(pages[page].0)
                .font(PriorFont.title)
                .foregroundStyle(palette.ink)
            Text(pages[page].1)
                .font(PriorFont.body)
                .foregroundStyle(palette.ink)
            HStack(spacing: Space.s2) {
                ForEach(pages.indices, id: \.self) { index in
                    Capsule()
                        .fill(index == page ? palette.ink : palette.hairline)
                        .frame(width: index == page ? 24 : 8, height: 4)
                }
            }
            .padding(.top, Space.s2)
            .accessibilityHidden(true)
            Spacer()
            Button(page == pages.count - 1 ? "Tamam" : "Devam") {
                if page == pages.count - 1 {
                    store.finishIntro()
                } else {
                    page += 1
                }
            }
            .buttonStyle(PriorButtonStyle(kind: .primary))
        }
        .padding(Space.s4)
        .animation(.easeOut(duration: 0.2), value: page)
    }
}
