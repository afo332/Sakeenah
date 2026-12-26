import SwiftUI

@main
struct SakeenahApp: App {
    @StateObject private var store = DhikrStore()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .environment(\.layoutDirection, .rightToLeft)
                .environment(\.locale, Locale(identifier: "ar_SA"))
                .preferredColorScheme(store.appearanceMode.colorScheme)
                .tint(SakeenahTheme.emerald)
                .onChange(of: scenePhase) { _, newPhase in
                    if newPhase == .active {
                        store.refreshDayIfNeeded()
                    }
                }
        }
    }
}
