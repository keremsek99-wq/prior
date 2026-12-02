import SwiftUI
import PriorCore

/// Night window, two steps: first report what happened (blind), then see the bets and the points.
struct NightView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.palette) private var palette

    var body: some View {
        if let record = store.today, record.isComplete {
            if let bet = record.nextUnreported {
                NightReportView(record: record, bet: bet, title: "Bugün ne oldu?")
            } else if record.isResolved {
                NightResultsView(record: record)
            } else {
                ProgressView()
                    .tint(palette.ink)
            }
        } else {
            VStack(alignment: .leading, spacing: Space.s2) {
                Spacer()
                Text("Bu gece açılacak bahis yok.")
                    .font(PriorFont.title)
                    .foregroundStyle(palette.ink)
                Text("Yeni bahisler 07:00'de.")
                    .font(PriorFont.body)
                    .foregroundStyle(palette.muted)
                Spacer()
                KasaView()
            }
            .padding(Space.s6)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

/// Step 1. The morning bet is hidden on purpose: you say what happened before you see what you predicted.
struct NightReportView: View {
    let record: DayRecord
    let bet: Bet
    let title: String
    @EnvironmentObject private var store: AppStore
    @Environment(\.palette) private var palette

    /// True when a skipped night is being closed the next day.
    let yesterday: Bool

    init(record: DayRecord, bet: Bet, title: String, yesterday: Bool = false) {
        self.record = record
        self.bet = bet
        self.title = title
        self.yesterday = yesterday
    }

    var body: some View {
        let reported = record.bets.filter { $0.claim != nil }.count
        VStack(spacing: Space.s4) {
            HStack {
                Text(title)
                    .font(PriorFont.label)
                    .foregroundStyle(palette.ink)
                Spacer()
                Text("\(reported + 1) / \(record.bets.count)")
                    .font(PriorFont.data)
                    .foregroundStyle(palette.muted)
            }
            .frame(height: 44)

            SwipeCard(graded: false) { right, _ in
                store.report(dayKey: record.dayKey, betID: bet.id, happened: right)
            } content: { tier, right in
                ReportCardFace(text: bet.question.recap(yesterday: yesterday), measured: bet.question.isMeasured, active: tier != nil, right: right)
            }
            .id(bet.id)
            .accessibilityElement(children: .combine)
            .accessibilityActions {
                Button("Oldu") { store.report(dayKey: record.dayKey, betID: bet.id, happened: true) }
                Button("Olmadı") { store.report(dayKey: record.dayKey, betID: bet.id, happened: false) }
            }

            HStack {
                Text("← Olmadı")
                Spacer()
                Text("Oldu →")
            }
            .font(PriorFont.data)
            .foregroundStyle(palette.muted)
            .frame(height: 44)
        }
        .padding(.horizontal, Space.s4)
        .padding(.bottom, Space.s4)
    }
}

private struct ReportCardFace: View {
    let text: String
    let measured: Bool
    let active: Bool
    let right: Bool
    @Environment(\.palette) private var palette

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            Text(text)
                .font(PriorFont.title)
            Spacer(minLength: Space.s4)
            if active {
                Text(right ? "Oldu" : "Olmadı")
                    .font(PriorFont.stake)
            }
            Text(measured ? "Önce sen söyle. Sonra telefon söyleyecek." : "Bahsini sonra göreceksin.")
                .font(PriorFont.caption)
        }
        .foregroundStyle(active ? palette.ground : palette.ink)
        .padding(Space.s6)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(
            RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                .fill(active ? palette.weight99 : palette.surface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                .strokeBorder(palette.hairline, lineWidth: active ? 0 : 1)
        )
        .animation(.easeOut(duration: 0.2), value: active)
    }
}

/// Step 2. Score, Kasa, then one card per bet, least confident first. Each card is turned by hand.
struct NightResultsView: View {
    let record: DayRecord
    /// Set when showing a recovered day: replaces the footer with a button that moves on.
    let onContinue: (() -> Void)?
    @EnvironmentObject private var store: AppStore
    @Environment(\.palette) private var palette
    @State private var opened: Set<String> = []

    init(record: DayRecord, onContinue: (() -> Void)? = nil) {
        self.record = record
        self.onContinue = onContinue
    }

    var body: some View {
        let bets = record.bets.sorted { $0.confidence < $1.confidence }
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text(store.score.map { String($0) } ?? "–")
                    .font(PriorFont.display)
                    .foregroundStyle(palette.ink)
                    .padding(.top, Space.s6)
                HStack {
                    Text("Kendini tanıma skoru")
                        .font(PriorFont.label)
                        .foregroundStyle(palette.ink)
                    Spacer()
                    Text(nightLine)
                        .font(PriorFont.data)
                        .foregroundStyle(palette.muted)
                }
                .padding(.top, Space.s2)

                KasaView()
                    .padding(.top, Space.s6)

                VStack(spacing: Space.s2) {
                    ForEach(bets) { bet in
                        RevealCardView(bet: bet, isOpen: opened.contains(bet.id), yesterday: onContinue != nil) {
                            guard !opened.contains(bet.id) else { return }
                            if bet.result?.unmeasured == true {
                                Haptics.commit()
                            } else {
                                Haptics.result(hit: bet.result?.hit == true)
                            }
                            withAnimation(.easeOut(duration: 0.25)) {
                                _ = opened.insert(bet.id)
                            }
                        }
                    }
                }
                .padding(.top, Space.s6)

                if let trust = store.trust, trust < 80 {
                    Text(verbatim: "Son 30 günde söylediğin ile telefonun ölçtüğü \(Format.percent(trust)) oranında uyuştu.")
                        .font(PriorFont.body)
                        .foregroundStyle(palette.ink)
                        .padding(.top, Space.s6)
                }

                if let onContinue = onContinue {
                    Button("Bugüne geç", action: onContinue)
                        .buttonStyle(PriorButtonStyle(kind: .primary))
                        .padding(.vertical, Space.s6)
                } else {
                    Text("Yeni bahisler 07:00'de.")
                        .font(PriorFont.caption)
                        .foregroundStyle(palette.muted)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, Space.s6)
                }
            }
            .padding(.horizontal, Space.s4)
        }
        .onAppear {
            // Launch argument `-demoOpen YES` shows every card already turned (for screenshots).
            if UserDefaults.standard.bool(forKey: "demoOpen") {
                opened = Set(record.bets.map { $0.id })
            }
        }
    }

    /// Unmeasured cards are closed but not part of the hit tally, so a missing reading is not a miss.
    private var nightLine: String {
        let when = onContinue == nil ? "bu gece" : "dün"
        guard record.scoredCount > 0 else { return "\(when) puan yok" }
        return "\(when) \(Format.signed(record.net)) · \(record.hits)/\(record.scoredCount)"
    }
}

/// Closed: only the confidence, in the weight of that tier. Open: what happened, the bet, the points.
struct RevealCardView: View {
    let bet: Bet
    let isOpen: Bool
    let yesterday: Bool
    let onTap: () -> Void
    @Environment(\.palette) private var palette

    init(bet: Bet, isOpen: Bool, yesterday: Bool = false, onTap: @escaping () -> Void) {
        self.bet = bet
        self.isOpen = isOpen
        self.yesterday = yesterday
        self.onTap = onTap
    }

    var body: some View {
        Button(action: onTap) {
            if isOpen, let result = bet.result {
                open(result)
            } else {
                closed
            }
        }
        .buttonStyle(.plain)
    }

    private var closed: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(Format.percent(bet.confidence))
                .font(PriorFont.stake)
            Spacer()
            Text("Çevirmek için dokun")
                .font(PriorFont.caption)
        }
        .foregroundStyle(palette.onCard(bet.tier))
        .padding(Space.s6)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: Radius.card, style: .continuous).fill(palette.card(bet.tier)))
    }

    private var claimText: String {
        bet.claim.map { $0 ? "oldu" : "olmadı" } ?? "–"
    }

    private func detail(_ result: BetResult) -> String {
        if result.unmeasured {
            return "Bahsin: \(bet.summary) · Sen: \(claimText) · Telefon ölçemedi."
        }
        guard let metric = bet.question.metric, let actual = result.actual else {
            return "Bahsin: \(bet.summary) · Sen: \(result.happened ? "oldu" : "olmadı")"
        }
        return "Bahsin: \(bet.summary) · Sen: \(claimText) · Telefon: \(metric.describe(actual))"
    }

    @ViewBuilder
    private func open(_ result: BetResult) -> some View {
        if result.unmeasured {
            unmeasured(result)
        } else {
            scored(result)
        }
    }

    /// No phone reading. The card closes without a number, a hit, or points.
    private func unmeasured(_ result: BetResult) -> some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            Text(bet.question.recap(yesterday: yesterday))
                .font(PriorFont.cardTitle)
                .foregroundStyle(palette.ink)
            Text(detail(result))
                .font(PriorFont.data)
                .foregroundStyle(palette.muted)
            Text("Ölçüm olmadığı için puan verilmedi.")
                .font(PriorFont.caption)
                .foregroundStyle(palette.ink)
        }
        .padding(Space.s6)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: Radius.card, style: .continuous).fill(palette.surface))
        .overlay(RoundedRectangle(cornerRadius: Radius.card, style: .continuous).strokeBorder(palette.hairline, lineWidth: 1))
    }

    private func scored(_ result: BetResult) -> some View {
        let tone = result.hit ? palette.hit : palette.miss
        return VStack(alignment: .leading, spacing: Space.s2) {
            Text(bet.question.recap(yesterday: yesterday))
                .font(PriorFont.cardTitle)
                .foregroundStyle(palette.ink)
            Text(detail(result))
                .font(PriorFont.data)
                .foregroundStyle(palette.muted)
            if result.claimMatched == false {
                Text("Söylediğin, telefonun ölçtüğüyle uyuşmadı. Puan ölçüme göre verildi.")
                    .font(PriorFont.caption)
                    .foregroundStyle(palette.ink)
            }
            HStack(alignment: .firstTextBaseline) {
                HStack(spacing: Space.s2) {
                    // Filled dot for a hit, empty ring for a miss: shape carries the meaning, not colour alone.
                    Circle()
                        .strokeBorder(tone, lineWidth: 2)
                        .background(Circle().fill(result.hit ? tone : Color.clear))
                        .frame(width: 12, height: 12)
                    Text(result.hit ? "Tuttu" : "Tutmadı")
                        .font(PriorFont.label)
                        .foregroundStyle(tone)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 0) {
                    if bet.doubled {
                        Text("Çift")
                            .font(PriorFont.caption)
                            .foregroundStyle(palette.muted)
                    }
                    Text(Format.signed(result.points))
                        .font(PriorFont.stake)
                        .foregroundStyle(palette.ink)
                }
            }
            .padding(.top, Space.s2)
        }
        .padding(Space.s6)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: Radius.card, style: .continuous).fill(palette.surface))
        .overlay(RoundedRectangle(cornerRadius: Radius.card, style: .continuous).strokeBorder(palette.hairline, lineWidth: 1))
    }
}
