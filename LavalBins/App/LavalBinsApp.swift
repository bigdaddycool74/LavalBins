import SwiftUI

@main
struct LavalBinsApp: App {
    @StateObject private var appState = AppState()

    var body: some Scene {
        WindowGroup {
            RootTabView()
                .environmentObject(appState)
                .tint(appState.activeTheme.accentColor)
                .preferredColorScheme(appState.appearanceMode.colorScheme)
                .task {
                    await appState.verifyIfDue()
                }
        }
    }
}
