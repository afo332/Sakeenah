import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var store: DhikrStore

    var body: some View {
        TabView(selection: $store.selectedTab) {
            HomeView()
                .tabItem {
                    Label(AppTab.home.title, systemImage: AppTab.home.icon)
                }
                .tag(AppTab.home)

            AdhkarLibraryView()
                .tabItem {
                    Label(AppTab.adhkar.title, systemImage: AppTab.adhkar.icon)
                }
                .tag(AppTab.adhkar)

            TasbeehView()
                .tabItem {
                    Label(AppTab.tasbeeh.title, systemImage: AppTab.tasbeeh.icon)
                }
                .tag(AppTab.tasbeeh)

            PrayerAndQiblaView()
                .tabItem {
                    Label(AppTab.prayer.title, systemImage: AppTab.prayer.icon)
                }
                .tag(AppTab.prayer)

            SettingsView()
                .tabItem {
                    Label(AppTab.settings.title, systemImage: AppTab.settings.icon)
                }
                .tag(AppTab.settings)
        }
        .tint(SakeenahTheme.emerald)
    }
}
