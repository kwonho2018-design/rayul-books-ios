import Foundation

/// GitHub 저장소의 JSON 파일과 1:1로 대응하는 전송 모델들.
/// 디코딩 + 검증을 통과한 데이터만 SwiftData에 저장된다.

// MARK: - manifest.json

struct ManifestDTO: Decodable {
    let schemaVersion: Int
    let contentVersion: Int
    let lastUpdated: Date
    let minimumAppVersion: String?
    let forceRefresh: Bool?
    let books: [ManifestBookEntry]
    let collectionsPath: String?
    let categoriesPath: String?
}

struct ManifestBookEntry: Decodable {
    let id: String
    let title: String
    let author: String
    let updatedAt: Date
    let jsonPath: String
    let markdownPath: String?
    let coverPath: String?
    let sha256: String?
}

// MARK: - books/*.json

struct BookDTO: Decodable {
    let id: String
    let title: String
    let subtitle: String?
    let author: String
    let publisher: String?
    let publishedYear: Int?
    let isbn: String?
    let coverImage: String?
    let category: String
    let tags: [String]
    let difficulty: String
    let estimatedReadMinutes: Int?
    let curatorScore: Int?
    let oneLine: String
    let whyRead: String
    let summary: [String]
    let keyQuotes: [String]
    let recommendedFor: [String]?
    let relatedBookIds: [String]?
    let curatorNote: String?
    let markdownPath: String?
    let createdAt: Date?
    let updatedAt: Date?

    /// 가벼운 스키마 검증. 실패하면 해당 파일만 건너뛰고 기존 캐시를 유지한다.
    func validate() throws {
        guard !id.trimmingCharacters(in: .whitespaces).isEmpty else {
            throw ContentValidationError.missingField("id")
        }
        guard !title.trimmingCharacters(in: .whitespaces).isEmpty else {
            throw ContentValidationError.missingField("title")
        }
        guard !author.trimmingCharacters(in: .whitespaces).isEmpty else {
            throw ContentValidationError.missingField("author")
        }
        guard !category.trimmingCharacters(in: .whitespaces).isEmpty else {
            throw ContentValidationError.missingField("category")
        }
        guard BookDifficulty(rawValue: difficulty) != nil else {
            throw ContentValidationError.invalidValue("difficulty", difficulty)
        }
        if let score = curatorScore, !(0...100).contains(score) {
            throw ContentValidationError.invalidValue("curatorScore", String(score))
        }
    }
}

enum ContentValidationError: LocalizedError, Equatable {
    case missingField(String)
    case invalidValue(String, String)

    var errorDescription: String? {
        switch self {
        case .missingField(let field): "필수 필드 누락: \(field)"
        case .invalidValue(let field, let value): "잘못된 값: \(field) = \(value)"
        }
    }
}

// MARK: - collections.json / categories.json

struct CollectionsFileDTO: Decodable {
    let collections: [CollectionDTO]
}

struct CollectionDTO: Decodable {
    let id: String
    let title: String
    let description: String?
    let coverPath: String?
    let bookIds: [String]
}

struct CategoriesFileDTO: Decodable {
    let categories: [CategoryDTO]
}

struct CategoryDTO: Decodable {
    let id: String
    let name: String
    let emoji: String?
}

// MARK: - 공용 디코더

extension JSONDecoder {
    /// 콘텐츠 저장소의 ISO8601 날짜("2026-06-10T09:00:00+09:00")를 처리하는 디코더
    static let content: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }()
}
