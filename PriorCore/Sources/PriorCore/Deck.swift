import Foundation

/// Self-reported questions. Every one must be answerable by 22:00 the same day.
/// Polarity is mixed on purpose: "it happened" is not always the outcome people wish for,
/// so answering everything the same way does not look good or score well.
public enum QuestionBank {
    public static let all: [Question] = [
        Question(id: "h1", category: .hareket, text: "Bugün en az bir kez asansör yerine merdiven kullanır mısın?", recap: "Bugün asansör yerine merdiven kullandın mı?"),
        Question(id: "h2", category: .hareket, text: "Bugün 10 dakika esneme hareketi yapar mısın?", recap: "Bugün 10 dakika esneme hareketi yaptın mı?"),
        Question(id: "b1", category: .beslenme, text: "Bugün tatlı yer misin?", recap: "Bugün tatlı yedin mi?"),
        Question(id: "b2", category: .beslenme, text: "Bugün en az 2 litre su içer misin?", recap: "Bugün en az 2 litre su içtin mi?"),
        Question(id: "b3", category: .beslenme, text: "Bugün dışarıdan yemek söyler misin?", recap: "Bugün dışarıdan yemek söyledin mi?"),
        Question(id: "b4", category: .beslenme, text: "Bugün 21:00'den sonra bir şey yer misin?", recap: "Bugün 21:00'den sonra bir şey yedin mi?"),
        Question(id: "u1", category: .uyku, text: "Bugün gündüz kestirir misin?", recap: "Bugün gündüz kestirdin mi?"),
        Question(id: "u2", category: .uyku, text: "Bugün 15:00'ten sonra kahve içer misin?", recap: "Bugün 15:00'ten sonra kahve içtin mi?"),
        Question(id: "e1", category: .ekran, text: "Bugün yemek yerken telefona bakar mısın?", recap: "Bugün yemek yerken telefona baktın mı?"),
        Question(id: "e2", category: .ekran, text: "Bugün bir dizi ya da film izler misin?", recap: "Bugün bir dizi ya da film izledin mi?"),
        Question(id: "e3", category: .ekran, text: "Bugün sosyal medyada bir şey paylaşır mısın?", recap: "Bugün sosyal medyada bir şey paylaştın mı?"),
        Question(id: "s1", category: .sosyal, text: "Bugün ailenden birini arar mısın?", recap: "Bugün ailenden birini aradın mı?"),
        Question(id: "s2", category: .sosyal, text: "Bugün ertelediğin bir mesaja cevap yazar mısın?", recap: "Bugün ertelediğin bir mesaja cevap yazdın mı?"),
        Question(id: "s3", category: .sosyal, text: "Bugün biriyle 15 dakikadan uzun yüz yüze sohbet eder misin?", recap: "Bugün biriyle 15 dakikadan uzun yüz yüze sohbet ettin mi?"),
        Question(id: "o1", category: .odak, text: "Bugün en önemli işini öğleden önce bitirir misin?", recap: "Bugün en önemli işini öğleden önce bitirdin mi?"),
        Question(id: "o2", category: .odak, text: "Bugün en az 20 sayfa kitap okur musun?", recap: "Bugün en az 20 sayfa kitap okudun mu?"),
        Question(id: "o3", category: .odak, text: "Bugün bir işi yarına erteler misin?", recap: "Bugün bir işi yarına erteledin mi?"),
        Question(id: "o4", category: .odak, text: "Bugün 30 dakika kesintisiz tek bir işe odaklanır mısın?", recap: "Bugün 30 dakika kesintisiz tek bir işe odaklandın mı?"),
        Question(id: "p1", category: .para, text: "Bugün planlamadığın bir şey satın alır mısın?", recap: "Bugün planlamadığın bir şey satın aldın mı?"),
        Question(id: "p2", category: .para, text: "Bugün hiç para harcamadan günü kapatır mısın?", recap: "Bugün hiç para harcamadan günü kapattın mı?")
    ]
}

/// The app picks the questions, not the user.
public enum Deck {
    public static let measuredPerDay = 2
    public static let selfReportPerDay = 3
    public static let historyWindow = 14
    public static let minimumHistory = 5
    /// A self-reported question is not repeated within this many days.
    public static let repeatGapDays = 2

    /// Measured thresholds sit at the user's own median, so each bet is close to a coin flip
    /// and there are no free points.
    public static func threshold(for metric: Metric, history: [Double]) -> Double {
        let recent = Array(history.suffix(historyWindow))
        guard recent.count >= minimumHistory else { return metric.defaultThreshold }
        let sorted = recent.sorted()
        let middle = sorted.count / 2
        let median = sorted.count % 2 == 0 ? (sorted[middle - 1] + sorted[middle]) / 2 : sorted[middle]
        let stepped = (median / metric.step).rounded() * metric.step
        return max(metric.step, stepped)
    }

    /// Measured values per metric, oldest first, taken from settled bets.
    public static func history(from days: [DayRecord]) -> [Metric: [Double]] {
        var out: [Metric: [Double]] = [:]
        for day in days.sorted(by: { $0.dayKey < $1.dayKey }) {
            for bet in day.bets {
                if let metric = bet.question.metric, let actual = bet.result?.actual {
                    out[metric, default: []].append(actual)
                }
            }
        }
        return out
    }

    /// Builds the day's five cards. `dayIndex` is any number that grows by one per day;
    /// the same inputs always give the same deck.
    public static func build(dayIndex: Int, days: [DayRecord]) -> [Question] {
        let index = abs(dayIndex)

        // Two of the three measured metrics, rotating daily.
        let past = history(from: days)
        let metrics = Metric.allCases
        var measured: [Question] = []
        for offset in 0..<min(measuredPerDay, metrics.count) {
            let metric = metrics[(index + offset) % metrics.count]
            measured.append(.measured(metric, threshold: threshold(for: metric, history: past[metric] ?? [])))
        }

        // Three self-reported questions from different categories, skipping recent ones.
        let recentIDs = Set(
            days.sorted { $0.dayKey < $1.dayKey }
                .suffix(repeatGapDays)
                .flatMap { $0.questions.map { $0.id } }
        )
        let bank = QuestionBank.all
        let start = (index * 7) % bank.count
        let rotated = Array(bank[start...] + bank[..<start])

        var picked: [Question] = []
        var usedCategories = Set<Category>()
        for question in rotated where picked.count < selfReportPerDay {
            if recentIDs.contains(question.id) || usedCategories.contains(question.category) { continue }
            picked.append(question)
            usedCategories.insert(question.category)
        }
        // Not enough variety left: relax the rules rather than ship a short deck.
        for question in rotated where picked.count < selfReportPerDay {
            if !picked.contains(question) { picked.append(question) }
        }

        // Interleave so measured and self-reported cards alternate.
        var deck: [Question] = []
        var selfQueue = picked
        var measuredQueue = measured
        while !selfQueue.isEmpty || !measuredQueue.isEmpty {
            if !selfQueue.isEmpty { deck.append(selfQueue.removeFirst()) }
            if !measuredQueue.isEmpty { deck.append(measuredQueue.removeFirst()) }
        }
        return deck
    }
}
