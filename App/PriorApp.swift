import SwiftUI

@main
struct PriorApp: App {
    @StateObject private var store = AppStore.make()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
        }
    }
}
