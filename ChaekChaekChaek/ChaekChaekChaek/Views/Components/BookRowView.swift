import SwiftUI

/// 목록/검색 결과에서 쓰는 책 한 줄 표시.
struct BookRowView: View {
    let book: Book
    /// 검색어가 있으면 제목·저자에 하이라이트를 적용한다.
    var highlightQuery: String = ""

    var body: some View {
        HStack(spacing: 14) {
            BookCoverView(title: book.title, coverPath: book.coverPath, width: 56)

            VStack(alignment: .leading, spacing: 4) {
                Text(highlighted(book.title))
                    .font(.headline)
                    .foregroundStyle(Color.ink)
                    .lineLimit(2)

                Text(highlighted(book.author))
                    .font(.subheadline)
                    .foregroundStyle(Color.inkSecondary)

                HStack(spacing: 6) {
                    DifficultyBadge(difficulty: book.difficulty)
                    Text("\(book.estimatedReadMinutes)분 읽기")
                        .font(.caption)
                        .foregroundStyle(Color.inkSecondary)
                }

                if !highlightQuery.isEmpty,
                   let snippet = SearchService.matchedSnippet(of: book, query: highlightQuery) {
                    Text(SearchService.highlight(snippet, query: highlightQuery))
                        .font(.caption)
                        .foregroundStyle(Color.inkSecondary)
                        .lineLimit(2)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(book.title), \(book.author), 난이도 \(book.difficulty.label)")
    }

    private func highlighted(_ text: String) -> AttributedString {
        highlightQuery.isEmpty ? AttributedString(text) : SearchService.highlight(text, query: highlightQuery)
    }
}

/// 가로 스크롤 카드 (홈 화면 최근 추가 등)
struct BookCardView: View {
    let book: Book

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            BookCoverView(title: book.title, coverPath: book.coverPath, width: 110)
            Text(book.title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.ink)
                .lineLimit(2)
            Text(book.author)
                .font(.caption)
                .foregroundStyle(Color.inkSecondary)
                .lineLimit(1)
        }
        .frame(width: 110, alignment: .leading)
    }
}
