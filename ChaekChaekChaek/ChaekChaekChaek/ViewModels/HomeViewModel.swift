import Foundation
import Observation

/// 홈 화면 로직. 데이터는 뷰의 @Query에서 받고, 여기서는 순수 변환만 한다.
@Observable
final class HomeViewModel {

    /// 오늘의 책: 날짜 기반으로 결정적으로 선택되어 하루 동안 고정된다.
    func todaysBook(from books: [Book], hiddenIDs: Set<String>, date: Date = .now) -> Book? {
        let visible = books.filter { !hiddenIDs.contains($0.id) }.sorted { $0.id < $1.id }
        guard !visible.isEmpty else { return nil }
        let dayOfYear = Calendar.current.ordinality(of: .day, in: .year, for: date) ?? 1
        let year = Calendar.current.component(.year, from: date)
        return visible[(dayOfYear + year) % visible.count]
    }

    /// 최근 추가된 책 (createdAt 내림차순)
    func recentBooks(from books: [Book], hiddenIDs: Set<String>, limit: Int = 6) -> [Book] {
        books
            .filter { !hiddenIDs.contains($0.id) }
            .sorted { $0.createdAt > $1.createdAt }
            .prefix(limit)
            .map { $0 }
    }

    /// 인기 태그: 등장 횟수 순
    func popularTags(from books: [Book], limit: Int = 10) -> [String] {
        var counts: [String: Int] = [:]
        for book in books {
            for tag in book.tags {
                counts[tag, default: 0] += 1
            }
        }
        return counts
            .sorted { $0.value == $1.value ? $0.key < $1.key : $0.value > $1.value }
            .prefix(limit)
            .map(\.key)
    }

    /// 오늘의 인사이트: 모든 책의 핵심 문장 중 날짜 기반으로 하나 선택
    func todaysInsight(from books: [Book], date: Date = .now) -> (quote: String, book: Book)? {
        let pairs: [(String, Book)] = books
            .sorted { $0.id < $1.id }
            .flatMap { book in book.keyQuotes.map { ($0, book) } }
        guard !pairs.isEmpty else { return nil }
        let dayOfYear = Calendar.current.ordinality(of: .day, in: .year, for: date) ?? 1
        let pair = pairs[dayOfYear % pairs.count]
        return (quote: pair.0, book: pair.1)
    }
}
