import Foundation
import SwiftData

/// 저장함 상태. 사용자 기기에만 저장된다.
enum ReadingStatus: String, Codable, CaseIterable, Identifiable {
    case wantToRead
    case reading
    case finished
    case hidden

    var id: String { rawValue }

    var label: String {
        switch self {
        case .wantToRead: "읽고 싶어요"
        case .reading: "읽는 중"
        case .finished: "다 읽음"
        case .hidden: "숨김"
        }
    }

    var systemImage: String {
        switch self {
        case .wantToRead: "bookmark"
        case .reading: "book"
        case .finished: "checkmark.circle"
        case .hidden: "eye.slash"
        }
    }
}

/// 책 한 권에 대한 사용자의 저장 상태.
/// 콘텐츠(Book)와 분리해 두어 동기화로 책이 갱신·삭제돼도 사용자 데이터는 유지된다.
@Model
final class UserBookState {
    @Attribute(.unique) var bookID: String
    var statusRaw: String
    var savedAt: Date
    var updatedAt: Date

    var status: ReadingStatus {
        get { ReadingStatus(rawValue: statusRaw) ?? .wantToRead }
        set {
            statusRaw = newValue.rawValue
            updatedAt = .now
        }
    }

    init(bookID: String, status: ReadingStatus, savedAt: Date = .now) {
        self.bookID = bookID
        self.statusRaw = status.rawValue
        self.savedAt = savedAt
        self.updatedAt = savedAt
    }
}

/// 독서 노트: 별점, 메모, 인상 깊은 문장, 시작/완료일. 기기에만 저장.
@Model
final class UserNote {
    @Attribute(.unique) var bookID: String
    var rating: Int
    var memo: String
    var quotes: [String]
    var startedAt: Date?
    var finishedAt: Date?
    var updatedAt: Date

    init(bookID: String, rating: Int = 0, memo: String = "", quotes: [String] = [], startedAt: Date? = nil, finishedAt: Date? = nil) {
        self.bookID = bookID
        self.rating = rating
        self.memo = memo
        self.quotes = quotes
        self.startedAt = startedAt
        self.finishedAt = finishedAt
        self.updatedAt = .now
    }
}

/// 독서 시간 기록 한 건. 독서 타이머/수동 입력으로 쌓인다. 기기에만 저장.
@Model
final class ReadingSession {
    var bookID: String
    var date: Date
    var minutes: Int
    var createdAt: Date

    init(bookID: String, date: Date = .now, minutes: Int) {
        self.bookID = bookID
        self.date = date
        self.minutes = minutes
        self.createdAt = .now
    }
}

/// 동기화 메타데이터. 단일 레코드(key = "main")만 사용한다.
@Model
final class SyncMetadata {
    @Attribute(.unique) var key: String
    var schemaVersion: Int
    var contentVersion: Int
    var lastSyncedAt: Date?
    /// 아직 원격 동기화에 성공한 적 없이 번들 샘플만 들어 있는 상태인지
    var isFromBundle: Bool

    init(key: String = "main", schemaVersion: Int = 1, contentVersion: Int = 0, lastSyncedAt: Date? = nil, isFromBundle: Bool = true) {
        self.key = key
        self.schemaVersion = schemaVersion
        self.contentVersion = contentVersion
        self.lastSyncedAt = lastSyncedAt
        self.isFromBundle = isFromBundle
    }
}
