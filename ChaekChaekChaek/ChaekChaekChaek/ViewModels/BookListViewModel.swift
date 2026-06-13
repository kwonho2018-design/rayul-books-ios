import Foundation
import Observation

enum BookSortOption: String, CaseIterable, Identifiable {
    case latest = "최신순"
    case title = "제목순"
    case author = "저자순"
    case score = "추천순"

    var id: String { rawValue }
}

/// 책장(목록) 화면의 필터/정렬 상태와 적용 로직.
@Observable
final class BookListViewModel {
    var searchText = ""
    var selectedCategoryID: String?
    var selectedTags: Set<String> = []
    var selectedDifficulty: BookDifficulty?
    var sortOption: BookSortOption = .latest

    var hasActiveFilters: Bool {
        selectedCategoryID != nil || !selectedTags.isEmpty || selectedDifficulty != nil
    }

    func resetFilters() {
        selectedCategoryID = nil
        selectedTags.removeAll()
        selectedDifficulty = nil
    }

    func toggleTag(_ tag: String) {
        if selectedTags.contains(tag) {
            selectedTags.remove(tag)
        } else {
            selectedTags.insert(tag)
        }
    }

    /// 전체 책 목록에 검색·필터·정렬을 적용한다. 숨긴 책은 제외.
    func apply(to books: [Book], hiddenIDs: Set<String>) -> [Book] {
        var result = books.filter { !hiddenIDs.contains($0.id) }

        if let categoryID = selectedCategoryID {
            result = result.filter { $0.categoryID == categoryID }
        }
        if !selectedTags.isEmpty {
            result = result.filter { !selectedTags.isDisjoint(with: $0.tags) }
        }
        if let difficulty = selectedDifficulty {
            result = result.filter { $0.difficulty == difficulty }
        }
        if !searchText.trimmingCharacters(in: .whitespaces).isEmpty {
            result = SearchService.search(result, query: searchText)
        }

        switch sortOption {
        case .latest:
            result.sort { $0.createdAt > $1.createdAt }
        case .title:
            result.sort { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
        case .author:
            result.sort { $0.author.localizedStandardCompare($1.author) == .orderedAscending }
        case .score:
            result.sort { $0.curatorScore > $1.curatorScore }
        }
        return result
    }

    /// 현재 콘텐츠에 존재하는 모든 태그 (필터 UI용)
    func allTags(in books: [Book]) -> [String] {
        Array(Set(books.flatMap(\.tags))).sorted()
    }
}
