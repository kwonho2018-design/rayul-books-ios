import SwiftUI
import SwiftData

@main
struct ChaekApp: App {
    let container: ModelContainer
    @State private var syncService: ContentSyncService

    init() {
        let schema = Schema([
            Book.self,
            BookCollection.self,
            BookCategory.self,
            UserBookState.self,
            UserNote.self,
            ReadingSession.self,
            SyncMetadata.self
        ])

        do {
            container = try ModelContainer(for: schema)
        } catch {
            // 마이그레이션 실패 시: 콘텐츠는 GitHub에서 다시 받을 수 있고
            // 사용자 데이터 손실보다는 앱 실행 불가가 더 나쁘므로 저장소를 비우고 재생성한다.
            let storeURL = URL.applicationSupportDirectory.appending(path: "default.store")
            try? FileManager.default.removeItem(at: storeURL)
            do {
                container = try ModelContainer(for: schema)
            } catch {
                // 최후의 수단: 메모리 전용으로라도 실행한다.
                let config = ModelConfiguration(isStoredInMemoryOnly: true)
                container = try! ModelContainer(for: schema, configurations: config)
            }
        }

        _syncService = State(initialValue: ContentSyncService(
            remote: RemoteContentRepository(),
            local: LocalContentRepository()
        ))
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(syncService)
                .tint(.warmAccent)
        }
        .modelContainer(container)
    }
}
