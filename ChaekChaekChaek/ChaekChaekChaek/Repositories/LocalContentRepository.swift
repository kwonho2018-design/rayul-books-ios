import Foundation
import SwiftData

/// SwiftData에 콘텐츠를 읽고 쓰는 로컬 저장소.
/// 콘텐츠(Book/Collection/Category)와 사용자 데이터(UserBookState/UserNote/ReadingSession)를
/// 분리해서 다루며, 동기화·캐시 삭제는 콘텐츠만 건드린다.
@MainActor
struct LocalContentRepository {

    // MARK: - 조회

    func syncMetadata(context: ModelContext) -> SyncMetadata {
        let descriptor = FetchDescriptor<SyncMetadata>()
        if let existing = (try? context.fetch(descriptor))?.first {
            return existing
        }
        let fresh = SyncMetadata()
        context.insert(fresh)
        return fresh
    }

    func book(id: String, context: ModelContext) -> Book? {
        var descriptor = FetchDescriptor<Book>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        return (try? context.fetch(descriptor))?.first
    }

    func bookCount(context: ModelContext) -> Int {
        (try? context.fetchCount(FetchDescriptor<Book>())) ?? 0
    }

    // MARK: - 콘텐츠 저장

    func upsert(dto: BookDTO, markdown: String?, context: ModelContext) {
        if let existing = book(id: dto.id, context: context) {
            existing.update(from: dto, markdownText: markdown)
        } else {
            let book = Book(id: dto.id, title: dto.title, author: dto.author, categoryID: dto.category)
            book.update(from: dto, markdownText: markdown)
            context.insert(book)
        }
    }

    /// manifest에서 사라진 책을 정리한다. 사용자 데이터(노트/세션)는 남겨 둔다.
    func pruneBooks(keeping ids: [String], context: ModelContext) {
        let keep = Set(ids)
        let all = (try? context.fetch(FetchDescriptor<Book>())) ?? []
        for book in all where !keep.contains(book.id) {
            context.delete(book)
        }
    }

    func replaceCollections(_ file: CollectionsFileDTO, context: ModelContext) {
        let existing = (try? context.fetch(FetchDescriptor<BookCollection>())) ?? []
        for collection in existing { context.delete(collection) }
        for (index, dto) in file.collections.enumerated() {
            context.insert(BookCollection(
                id: dto.id,
                title: dto.title,
                about: dto.description ?? "",
                coverPath: dto.coverPath,
                bookIDs: dto.bookIds,
                sortOrder: index
            ))
        }
    }

    func replaceCategories(_ file: CategoriesFileDTO, context: ModelContext) {
        let existing = (try? context.fetch(FetchDescriptor<BookCategory>())) ?? []
        for category in existing { context.delete(category) }
        for (index, dto) in file.categories.enumerated() {
            context.insert(BookCategory(id: dto.id, name: dto.name, emoji: dto.emoji, sortOrder: index))
        }
    }

    func updateSyncMetadata(contentVersion: Int, schemaVersion: Int, context: ModelContext) {
        let meta = syncMetadata(context: context)
        meta.contentVersion = contentVersion
        meta.schemaVersion = schemaVersion
        meta.lastSyncedAt = .now
        meta.isFromBundle = false
    }

    // MARK: - 번들 샘플 콘텐츠 (첫 실행 / 캐시 삭제 후)

    /// DB가 비어 있으면 앱 번들의 SampleContent를 심는다.
    func seedSampleContentIfNeeded(context: ModelContext) {
        guard bookCount(context: context) == 0 else { return }
        seedSampleContent(context: context)
    }

    func seedSampleContent(context: ModelContext) {
        guard let manifestData = bundleData(path: "manifest.json"),
              let manifest = try? JSONDecoder.content.decode(ManifestDTO.self, from: manifestData)
        else { return }

        for entry in manifest.books {
            guard let bookData = bundleData(path: entry.jsonPath),
                  let dto = try? JSONDecoder.content.decode(BookDTO.self, from: bookData),
                  (try? dto.validate()) != nil
            else { continue }
            let markdown = (entry.markdownPath ?? dto.markdownPath)
                .flatMap { bundleData(path: $0) }
                .flatMap { String(data: $0, encoding: .utf8) }
            upsert(dto: dto, markdown: markdown, context: context)
        }

        if let path = manifest.collectionsPath,
           let data = bundleData(path: path),
           let file = try? JSONDecoder.content.decode(CollectionsFileDTO.self, from: data) {
            replaceCollections(file, context: context)
        }
        if let path = manifest.categoriesPath,
           let data = bundleData(path: path),
           let file = try? JSONDecoder.content.decode(CategoriesFileDTO.self, from: data) {
            replaceCategories(file, context: context)
        }

        let meta = syncMetadata(context: context)
        meta.contentVersion = manifest.contentVersion
        meta.schemaVersion = manifest.schemaVersion
        meta.isFromBundle = true

        try? context.save()
    }

    /// 캐시 삭제: 콘텐츠만 지우고 번들 샘플로 되돌린다. 사용자 데이터는 보존.
    func resetContentToBundle(context: ModelContext) {
        for book in (try? context.fetch(FetchDescriptor<Book>())) ?? [] { context.delete(book) }
        for collection in (try? context.fetch(FetchDescriptor<BookCollection>())) ?? [] { context.delete(collection) }
        for category in (try? context.fetch(FetchDescriptor<BookCategory>())) ?? [] { context.delete(category) }
        for meta in (try? context.fetch(FetchDescriptor<SyncMetadata>())) ?? [] { context.delete(meta) }
        try? context.save()
        seedSampleContent(context: context)
    }

    /// 번들 SampleContent에서 상대 경로로 파일을 찾는다.
    /// 폴더 레퍼런스(파란 폴더)와 그룹(노란 폴더) 둘 다 지원한다.
    private func bundleData(path: String) -> Data? {
        let url = (path as NSString).deletingPathExtension
        let ext = (path as NSString).pathExtension
        let subdirectory = (url as NSString).deletingLastPathComponent
        let name = (url as NSString).lastPathComponent

        let candidates = [
            Bundle.main.url(forResource: name, withExtension: ext,
                            subdirectory: subdirectory.isEmpty ? "SampleContent" : "SampleContent/\(subdirectory)"),
            Bundle.main.url(forResource: name, withExtension: ext, subdirectory: subdirectory.isEmpty ? nil : subdirectory),
            Bundle.main.url(forResource: name, withExtension: ext)
        ]
        for case let candidate? in candidates {
            if let data = try? Data(contentsOf: candidate) { return data }
        }
        return nil
    }
}
