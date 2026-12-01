import Foundation
import PriorCore

/// The snapshot the widget reads. The app group is `group.com.keremsekerci.prior`.
enum BoardStore {
    static let suiteName = "group.com.keremsekerci.prior"
    private static let key = "prior.board"

    static func write(_ state: BoardState) {
        guard let defaults = UserDefaults(suiteName: suiteName),
              let data = try? JSONEncoder().encode(state) else { return }
        defaults.set(data, forKey: key)
    }

    static func read() -> BoardState? {
        guard let data = UserDefaults(suiteName: suiteName)?.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(BoardState.self, from: data)
    }
}
