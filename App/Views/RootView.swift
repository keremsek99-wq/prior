import SwiftUI
import PriorCore

struct RootView: View {
    @EnvironmentObject private var store: AppStore
    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        let palette = store.isDaytime ? Palette.sabah : Palette.gece
        ZStack {
            palette.ground.ignoresSafeArea()
            content
        }
        .environment(\.palette, palette)
        // The theme follows the clock, not the system setting.
        .preferredColorScheme(store.isDaytime ? .light : .dark)
        .task { await store.start() }
        .onReceive(timer) { store.tick($0) }
    }

    @ViewBuilder
    private var content: some View {
        if store.needsIntro {
            OnboardingView()
        } else if store.needsPermission {
            PermissionView()
        } else if let record = store.recovered {
            // A skipped night was just closed: show its results before today's cards.
            NightResultsView(record: record) { store.finishRecovery() }
        } else if let record = store.pending {
            if let bet = record.nextUnreported {
                NightReportView(record: record, bet: bet, title: "Dün ne oldu?", yesterday: true)
            } else {
                ProgressView()
            }
        } else {
            switch store.window {
            case .morning: MorningView()
            case .locked: LockedView()
            case .night: NightView()
            }
        }
    }
}

struct PermissionView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.palette) private var palette

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s4) {
            Spacer()
            Text("PRIOR")
                .font(PriorFont.stake)
                .foregroundStyle(palette.ink)
            Text("Sabah kendi günün hakkında bahis oynarsın. Gece ne olduğunu söylersin. Adım, egzersiz ve mesafe bahislerinde sonucu telefonun açıklar.")
                .font(PriorFont.body)
                .foregroundStyle(palette.ink)
            Text("Bunun için Sağlık verilerinden yalnızca adım, egzersiz süresi ve yürüme mesafesi okunur. Hiçbir veri yazılmaz, cihazdan çıkmaz.")
                .font(PriorFont.body)
                .foregroundStyle(palette.muted)
            Spacer()
            Button("Devam") {
                Task { await store.grantPermission() }
            }
            .buttonStyle(PriorButtonStyle(kind: .primary))
        }
        .padding(Space.s4)
    }
}

struct PriorButtonStyle: ButtonStyle {
    enum Kind { case primary, secondary }
    let kind: Kind

    func makeBody(configuration: Configuration) -> some View {
        PriorButtonBody(kind: kind, configuration: configuration)
    }
}

private struct PriorButtonBody: View {
    let kind: PriorButtonStyle.Kind
    let configuration: ButtonStyleConfiguration
    @Environment(\.palette) private var palette
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        configuration.label
            .font(PriorFont.button)
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .foregroundStyle(kind == .primary ? palette.ground : palette.ink)
            .background(
                Capsule().fill(kind == .primary ? (configuration.isPressed ? palette.weight85 : palette.weight99) : Color.clear)
            )
            .overlay(
                Capsule().strokeBorder(palette.ink, lineWidth: kind == .secondary ? 1.5 : 0)
            )
            .opacity(isEnabled ? 1 : 0.45)
    }
}
