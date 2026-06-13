import Foundation
import SwiftData

enum BookDifficulty: String, Codable, CaseIterable, Identifiable {
    case beginner
    case intermediate
    case advanced

    var id: String { rawValue }

    var label: String {
        switch self {
        case .beginner: "입문"
        case .intermediate: "중급"
        case .advanced: "심화"
        }
    }
}

@Model
final class Book {
    @Attribute(.unique) var id: String
    var title: String
    var subtitle: String?
    var author: String
    var publisher: String?
    var publishedYear: Int?
    var isbn: String?
    var coverPath: String?
    var categoryID: String
    var tags: [String]
    var difficultyRaw: String
    var estimatedReadMinutes: Int
    var curatorScore: Int
    var oneLine: String
    var whyRead: String
    var summary: [String]
    var keyQuotes: [String]
    var recommendedFor: [String]
    var relatedBookIDs: [String]
    var curatorNote: String?
    var markdownPath: String?
    /// 동기화 시 함께 받아 로컬에 저장하는 상세 노트 원문 (오프라인 대비)
    var markdownText: String?
    var createdAt: Date
    var updatedAt: Date

    var difficulty: BookDifficulty {
        BookDifficulty(rawValue: difficultyRaw) ?? .intermediate
    }

    init(
        id: String,
        title: String,
        subtitle: String? = nil,
        author: String,
        publisher: String? = nil,
        publishedYear: Int? = nil,
        isbn: String? = nil,
        coverPath: String? = nil,
        categoryID: String,
        tags: [String] = [],
        difficultyRaw: String = BookDifficulty.intermediate.rawValue,
        estimatedReadMinutes: Int = 10,
        curatorScore: Int = 0,
        oneLine: String = "",
        whyRead: String = "",
        summary: [String] = [],
        keyQuotes: [String] = [],
        recommendedFor: [String] = [],
        relatedBookIDs: [String] = [],
        curatorNote: String? = nil,
        markdownPath: String? = nil,
        markdownText: String? = nil,
        createdAt: Date = .now,
        updatedAt: Date = .now
    ) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.author = author
        self.publisher = publisher
        self.publishedYear = publishedYear
        self.isbn = isbn
        self.coverPath = coverPath
        self.categoryID = categoryID
        self.tags = tags
        self.difficultyRaw = difficultyRaw
        self.estimatedReadMinutes = estimatedReadMinutes
        self.curatorScore = curatorScore
        self.oneLine = oneLine
        self.whyRead = whyRead
        self.summary = summary
        self.keyQuotes = keyQuotes
        self.recommendedFor = recommendedFor
        self.relatedBookIDs = relatedBookIDs
        self.curatorNote = curatorNote
        self.markdownPath = markdownPath
        self.markdownText = markdownText
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    /// 원격/번들 DTO의 값으로 콘텐츠 필드를 덮어쓴다. (사용자 데이터는 별도 모델이라 안전)
    func update(from dto: BookDTO, markdownText: String?) {
        title = dto.title
        subtitle = dto.subtitle
        author = dto.author
        publisher = dto.publisher
        publishedYear = dto.publishedYear
        isbn = dto.isbn
        coverPath = dto.coverImage
        categoryID = dto.category
        tags = dto.tags
        difficultyRaw = dto.difficulty
        estimatedReadMinutes = dto.estimatedReadMinutes ?? 10
        curatorScore = dto.curatorScore ?? 0
        oneLine = dto.oneLine
        whyRead = dto.whyRead
        summary = dto.summary
        keyQuotes = dto.keyQuotes
        recommendedFor = dto.recommendedFor ?? []
        relatedBookIDs = dto.relatedBookIds ?? []
        curatorNote = dto.curatorNote
        markdownPath = dto.markdownPath
        if let markdownText { self.markdownText = markdownText }
        createdAt = dto.createdAt ?? createdAt
        updatedAt = dto.updatedAt ?? .now
    }
}
