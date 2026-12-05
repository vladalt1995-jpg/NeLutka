import SwiftData
import SwiftUI

@main
struct НаЛуткуApp: App {
    @State private var appState: AppState

    init() {
        _appState = State(initialValue: AppState())
    }

    var body: some Scene {
        WindowGroup {
            AppRootView()
                .environment(appState.dashboard)
                .environment(appState.transactions)
                .environment(appState.salaries)
                .environment(appState.loans)
                .environment(appState.apartment)
                .environment(appState.savings)
                .environment(appState.sync)
        }
        .modelContainer(appState.container)
    }
}
