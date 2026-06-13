import SwiftUI
import SwiftData

struct RootView: View {
    @AppStorage("hasSeenOnboarding") private var hasSeenOnboarding = false
    @Environment(ContentSyncService.self) private var syncService
    @Environment(\.modelContext) private var modelContext

    var body: some View {
        Group {
            if hasSeenOnboarding {
                mainTabs
            } else {
                OnboardingView {
                    hasSeenOnboarding = true
                }
            }
        }
        .task {
            await syncService.bootstrap(context: modelContext)
        }
    }

    private var mainTabs: some View {
        TabView {
            HomeView()
                .tabItem { Label("홈", systemImage: "house.fill") }

            BookListView()
                .tabItem { Label("책장", systemImage: "books.vertical.fill") }

            SearchView()
                .tabItem { Label("검색", systemImage: "magnifyingglass") }

            LibraryView()
                .tabItem { Label("저장함", systemImage: "bookmark.fill") }

            SettingsView()
                .tabItem { Label("설정", systemImage: "gearshape.fill") }
        }
    }
}
