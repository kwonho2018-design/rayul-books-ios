import Foundation
import SwiftData

/// 큐레이션 컬렉션. 예: "인생을 바꾸는 책", "기술자를 위한 인문학"
@Model
final class BookCollection {
    @Attribute(.unique) var id: String
    var title: String
    var about: String
    var coverPath: String?
    var bookIDs: [String]
    var sortOrder: Int

    init(id: String, title: String, about: String = "", coverPath: String? = nil, bookIDs: [String] = [], sortOrder: Int = 0) {
        self.id = id
        self.title = title
        self.about = about
        self.coverPath = coverPath
        self.bookIDs = bookIDs
        self.sortOrder = sortOrder
    }
}

/// 콘텐츠 카테고리. 예: software, design, self-improvement
@Model
final class BookCategory {
    @Attribute(.unique) var id: String
    var name: String
    var emoji: String?
    var sortOrder: Int

    init(id: String, name: String, emoji: String? = nil, sortOrder: Int = 0) {
        self.id = id
        self.name = name
        self.emoji = emoji
        self.sortOrder = sortOrder
    }
}
