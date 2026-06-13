import XCTest
import SwiftData
@testable import ChaekChaekChaek

// MARK: - 테스트용 Mock 원격 저장소

struct MockRemoteRepository: RemoteContentRepositoryProtocol {
    var manifestResult: Result<ManifestDTO, SyncError> = .failure(.network)
    var bookResults: [String: Result<BookDTO, SyncError>] = [:]
    var markdownResults: [String: String] = [:]

    func fetchManifest() async throws -> ManifestDTO {
        try manifestResult.get()
    }

    func fetchBook(at path: String) async throws -> BookDTO {
        guard let result = bookResults[path] else { throw SyncError.notFound(path) }
        return try result.get()
    }

    func fetchText(at path: String) async throws -> String {
        guard let text = markdownResults[path] else { throw SyncError.notFound(path) }
        return text
    }

    func fetchCollections(at path: String) async throws -> CollectionsFileDTO {
        throw SyncError.notFound(path)
    }

    func fetchCategories(at path: String) async throws -> CategoriesFileDTO {
        throw SyncError.notFound(path)
    }
}

// MARK: - 헬퍼

@MainActor
func makeInMemoryContext() throws -> ModelContext {
    let schema = Schema([
        Book.self, BookCollection.self, BookCategory.self,
        UserBookState.self, UserNote.self, ReadingSession.self, SyncMetadata.self
    ])
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try ModelContainer(for: schema, configurations: config)
    return ModelContext(container)
}

func makeBookDTO(id: String = "test-book", title: String = "테스트 책", author: String = "저자") -> BookDTO {
    BookDTO(
        id: id, title: title, subtitle: nil, author: author,
        publisher: nil, publishedYear: 2020, isbn: nil, coverImage: nil,
        category: "software", tags: ["개발"], difficulty: "intermediate",
        estimatedReadMinutes: 10, curatorScore: 80,
        oneLine: "한 줄 소개", whyRead: "읽을 이유",
        summary: ["요약 1"], keyQuotes: ["인용 1"],
        recommendedFor: nil, relatedBookIds: nil, curatorNote: nil,
        markdownPath: nil, createdAt: nil, updatedAt: Date()
    )
}

func makeManifestEntry(id: String, updatedAt: Date = .now) -> ManifestBookEntry {
    ManifestBookEntry(
        id: id, title: id, author: "저자", updatedAt: updatedAt,
        jsonPath: "books/\(id).json", markdownPath: nil, coverPath: nil, sha256: nil
    )
}

// MARK: - 1. manifest 파싱

final class ManifestParsingTests: XCTestCase {
    func testManifestDecoding() throws {
        let json = """
        {
          "schemaVersion": 1,
          "contentVersion": 12,
          "lastUpdated": "2026-06-10T09:00:00+09:00",
          "minimumAppVersion": "1.0.0",
          "forceRefresh": false,
          "books": [
            {
              "id": "clean-code",
              "title": "Clean Code",
              "author": "Robert C. Martin",
              "updatedAt": "2026-06-10T09:00:00+09:00",
              "jsonPath": "books/clean-code.json",
              "markdownPath": "markdown/clean-code.md",
              "coverPath": "images/clean-code-cover.jpg"
            }
          ],
          "collectionsPath": "collections.json",
          "categoriesPath": "categories.json"
        }
        """
        let manifest = try JSONDecoder.content.decode(ManifestDTO.self, from: Data(json.utf8))
        XCTAssertEqual(manifest.schemaVersion, 1)
        XCTAssertEqual(manifest.contentVersion, 12)
        XCTAssertEqual(manifest.books.count, 1)
        XCTAssertEqual(manifest.books[0].id, "clean-code")
        XCTAssertEqual(manifest.books[0].jsonPath, "books/clean-code.json")
    }

    func testManifestMissingRequiredFieldFails() {
        let json = #"{"schemaVersion": 1}"#
        XCTAssertThrowsError(
            try JSONDecoder.content.decode(ManifestDTO.self, from: Data(json.utf8))
        )
    }
}

// MARK: - 2. book JSON 파싱 / 9. 잘못된 JSON 무시

final class BookParsingTests: XCTestCase {
    func testBookDecodingAndValidation() throws {
        let json = """
        {
          "id": "clean-code",
          "title": "Clean Code",
          "author": "Robert C. Martin",
          "category": "software",
          "tags": ["개발"],
          "difficulty": "intermediate",
          "oneLine": "한 줄",
          "whyRead": "이유",
          "summary": ["요약"],
          "keyQuotes": ["인용"]
        }
        """
        let book = try JSONDecoder.content.decode(BookDTO.self, from: Data(json.utf8))
        XCTAssertNoThrow(try book.validate())
        XCTAssertEqual(book.id, "clean-code")
    }

    func testInvalidDifficultyFailsValidation() throws {
        let json = """
        {
          "id": "x", "title": "X", "author": "Y", "category": "software",
          "tags": [], "difficulty": "impossible",
          "oneLine": "a", "whyRead": "b", "summary": [], "keyQuotes": []
        }
        """
        let book = try JSONDecoder.content.decode(BookDTO.self, from: Data(json.utf8))
        XCTAssertThrowsError(try book.validate())
    }

    func testBrokenJSONFailsDecoding() {
        let json = #"{"id": "x", "title": }"#
        XCTAssertThrowsError(
            try JSONDecoder.content.decode(BookDTO.self, from: Data(json.utf8))
        )
    }
}

// MARK: - 3. contentVersion 비교

final class ContentVersionTests: XCTestCase {
    func testRemoteNewerTriggersSync() {
        XCTAssertTrue(ContentSyncService.shouldSync(localVersion: 1, remoteVersion: 2, force: false, isFromBundle: false))
    }

    func testRemoteSameOrLowerSkipsSync() {
        XCTAssertFalse(ContentSyncService.shouldSync(localVersion: 5, remoteVersion: 5, force: false, isFromBundle: false))
        XCTAssertFalse(ContentSyncService.shouldSync(localVersion: 5, remoteVersion: 3, force: false, isFromBundle: false))
    }

    func testForceAlwaysSyncs() {
        XCTAssertTrue(ContentSyncService.shouldSync(localVersion: 5, remoteVersion: 1, force: true, isFromBundle: false))
    }

    func testBundleContentAlwaysSyncs() {
        XCTAssertTrue(ContentSyncService.shouldSync(localVersion: 5, remoteVersion: 1, force: false, isFromBundle: true))
    }
}

// MARK: - 4. 오프라인 모드 / 9. 잘못된 파일 건너뛰기 (동기화 통합)

@MainActor
final class SyncTests: XCTestCase {

    func testOfflineKeepsExistingContent() async throws {
        let context = try makeInMemoryContext()
        let local = LocalContentRepository()
        local.upsert(dto: makeBookDTO(id: "existing"), markdown: nil, context: context)
        try context.save()

        let service = ContentSyncService(remote: MockRemoteRepository(), local: local)
        await service.sync(context: context, force: true)

        XCTAssertEqual(service.phase, .offline)
        XCTAssertTrue(service.isShowingOfflineContent)
        XCTAssertNotNil(local.book(id: "existing", context: context), "오프라인이어도 기존 콘텐츠는 유지된다")
    }

    func testInvalidBookIsSkippedAndOthersSync() async throws {
        let context = try makeInMemoryContext()
        let local = LocalContentRepository()

        let manifest = ManifestDTO(
            schemaVersion: 1, contentVersion: 2, lastUpdated: .now,
            minimumAppVersion: nil, forceRefresh: false,
            books: [makeManifestEntry(id: "good"), makeManifestEntry(id: "bad")],
            collectionsPath: nil, categoriesPath: nil
        )
        var remote = MockRemoteRepository(manifestResult: .success(manifest))
        remote.bookResults["books/good.json"] = .success(makeBookDTO(id: "good"))
        remote.bookResults["books/bad.json"] = .success(makeBookDTO(id: "bad", title: "   ")) // 빈 제목 → 검증 실패

        let service = ContentSyncService(remote: remote, local: local)
        await service.sync(context: context, force: true)

        XCTAssertEqual(service.phase, .synced(updated: 1, failed: 1))
        XCTAssertNotNil(local.book(id: "good", context: context))
        XCTAssertNil(local.book(id: "bad", context: context))
    }

    func testSchemaVersionMismatchAborts() async throws {
        let context = try makeInMemoryContext()
        let local = LocalContentRepository()
        local.upsert(dto: makeBookDTO(id: "keep"), markdown: nil, context: context)

        let manifest = ManifestDTO(
            schemaVersion: AppConfig.supportedSchemaVersion + 1,
            contentVersion: 99, lastUpdated: .now,
            minimumAppVersion: nil, forceRefresh: false,
            books: [], collectionsPath: nil, categoriesPath: nil
        )
        let remote = MockRemoteRepository(manifestResult: .success(manifest))
        let service = ContentSyncService(remote: remote, local: local)
        await service.sync(context: context, force: true)

        if case .failed = service.phase {} else {
            XCTFail("schemaVersion 불일치는 실패로 처리되어야 함: \(service.phase)")
        }
        XCTAssertNotNil(local.book(id: "keep", context: context), "기존 콘텐츠는 유지된다")
    }
}

// MARK: - 5. 검색 (초성 포함)

final class SearchTests: XCTestCase {
    private func makeBook(id: String, title: String, author: String = "저자", tags: [String] = []) -> Book {
        Book(id: id, title: title, author: author, categoryID: "software", tags: tags)
    }

    func testTitleSearch() {
        let books = [makeBook(id: "a", title: "클린 코드"), makeBook(id: "b", title: "아주 작은 습관의 힘")]
        let results = SearchService.search(books, query: "클린")
        XCTAssertEqual(results.map(\.id), ["a"])
    }

    func testCaseInsensitiveAuthorSearch() {
        let books = [makeBook(id: "a", title: "Clean Code", author: "Robert C. Martin")]
        XCTAssertEqual(SearchService.search(books, query: "robert").count, 1)
    }

    func testTagSearch() {
        let books = [makeBook(id: "a", title: "책", tags: ["리팩터링"])]
        XCTAssertEqual(SearchService.search(books, query: "리팩터링").count, 1)
    }

    func testChosungString() {
        XCTAssertEqual(HangulMatcher.chosungString("클린 코드"), "ㅋㄹ ㅋㄷ")
        XCTAssertTrue(HangulMatcher.isChosungQuery("ㅋㄹ"))
        XCTAssertFalse(HangulMatcher.isChosungQuery("클린"))
    }

    func testChosungSearch() {
        let books = [makeBook(id: "a", title: "클린 코드"), makeBook(id: "b", title: "습관의 힘")]
        XCTAssertEqual(SearchService.search(books, query: "ㅋㄹ").map(\.id), ["a"])
        XCTAssertEqual(SearchService.search(books, query: "ㅅㄱ").map(\.id), ["b"])
    }

    func testChosungHighlightRange() {
        let range = HangulMatcher.range(of: "ㅋㄷ", in: "클린 코드")
        XCTAssertNotNil(range)
        XCTAssertEqual(range.map { String("클린 코드"[$0]) }, "코드")
    }
}

// MARK: - 6. 필터

@MainActor
final class FilterTests: XCTestCase {
    private func sampleBooks() -> [Book] {
        [
            Book(id: "a", title: "가", author: "1", categoryID: "software", tags: ["개발"],
                 difficultyRaw: "beginner", curatorScore: 50, createdAt: Date(timeIntervalSince1970: 100)),
            Book(id: "b", title: "나", author: "2", categoryID: "design", tags: ["UX"],
                 difficultyRaw: "advanced", curatorScore: 90, createdAt: Date(timeIntervalSince1970: 200)),
            Book(id: "c", title: "다", author: "3", categoryID: "software", tags: ["개발", "UX"],
                 difficultyRaw: "intermediate", curatorScore: 70, createdAt: Date(timeIntervalSince1970: 300))
        ]
    }

    func testCategoryFilter() {
        let vm = BookListViewModel()
        vm.selectedCategoryID = "software"
        XCTAssertEqual(vm.apply(to: sampleBooks(), hiddenIDs: []).map(\.id).sorted(), ["a", "c"])
    }

    func testTagFilter() {
        let vm = BookListViewModel()
        vm.toggleTag("UX")
        XCTAssertEqual(vm.apply(to: sampleBooks(), hiddenIDs: []).map(\.id).sorted(), ["b", "c"])
    }

    func testDifficultyFilter() {
        let vm = BookListViewModel()
        vm.selectedDifficulty = .beginner
        XCTAssertEqual(vm.apply(to: sampleBooks(), hiddenIDs: []).map(\.id), ["a"])
    }

    func testHiddenBooksExcluded() {
        let vm = BookListViewModel()
        XCTAssertEqual(vm.apply(to: sampleBooks(), hiddenIDs: ["b"]).map(\.id).sorted(), ["a", "c"])
    }

    func testSortByScoreAndLatest() {
        let vm = BookListViewModel()
        vm.sortOption = .score
        XCTAssertEqual(vm.apply(to: sampleBooks(), hiddenIDs: []).map(\.id), ["b", "c", "a"])
        vm.sortOption = .latest
        XCTAssertEqual(vm.apply(to: sampleBooks(), hiddenIDs: []).map(\.id), ["c", "b", "a"])
    }
}

// MARK: - 7. 저장함 상태 변경

@MainActor
final class LibraryStateTests: XCTestCase {
    func testStatusTransitions() throws {
        let context = try makeInMemoryContext()
        let state = UserBookState(bookID: "clean-code", status: .wantToRead)
        context.insert(state)
        try context.save()

        state.status = .reading
        try context.save()

        let fetched = try context.fetch(FetchDescriptor<UserBookState>()).first
        XCTAssertEqual(fetched?.status, .reading)

        fetched?.status = .finished
        try context.save()
        XCTAssertEqual(try context.fetch(FetchDescriptor<UserBookState>()).first?.status, .finished)
    }
}

// MARK: - 8. 독서 기록 저장

@MainActor
final class ReadingLogTests: XCTestCase {
    func testNoteAndSessionPersistence() throws {
        let context = try makeInMemoryContext()
        let note = UserNote(bookID: "clean-code", rating: 5, memo: "최고", quotes: ["인용"])
        context.insert(note)
        context.insert(ReadingSession(bookID: "clean-code", minutes: 30))
        context.insert(ReadingSession(bookID: "clean-code", minutes: 15))
        try context.save()

        let notes = try context.fetch(FetchDescriptor<UserNote>())
        let sessions = try context.fetch(FetchDescriptor<ReadingSession>())
        XCTAssertEqual(notes.first?.rating, 5)
        XCTAssertEqual(sessions.reduce(0) { $0 + $1.minutes }, 45)
    }

    func testStats() {
        let sessions = [
            ReadingSession(bookID: "a", date: .now, minutes: 20),
            ReadingSession(bookID: "b", date: .now, minutes: 10)
        ]
        let states = [UserBookState(bookID: "a", status: .finished)]
        let stats = ReadingProgressService.stats(sessions: sessions, states: states)
        XCTAssertEqual(stats.totalMinutes, 30)
        XCTAssertEqual(stats.finishedCount, 1)
        XCTAssertEqual(stats.streakDays, 1)
    }
}

// MARK: - 10. 캐시 삭제

@MainActor
final class CacheClearTests: XCTestCase {
    func testResetClearsContentButKeepsUserData() throws {
        let context = try makeInMemoryContext()
        let local = LocalContentRepository()

        local.upsert(dto: makeBookDTO(id: "synced-book"), markdown: nil, context: context)
        context.insert(UserBookState(bookID: "synced-book", status: .reading))
        context.insert(UserNote(bookID: "synced-book", rating: 4))
        try context.save()

        local.resetContentToBundle(context: context)

        // 테스트 번들에는 SampleContent가 없으므로 콘텐츠는 비고,
        XCTAssertNil(local.book(id: "synced-book", context: context))
        // 사용자 데이터는 살아남는다.
        XCTAssertEqual(try context.fetch(FetchDescriptor<UserBookState>()).count, 1)
        XCTAssertEqual(try context.fetch(FetchDescriptor<UserNote>()).first?.rating, 4)
    }
}
