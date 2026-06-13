import SwiftUI
import SwiftData

/// 전체 검색: 제목·저자·태그·요약·코멘트, 초성 검색, 결과 하이라이트.
struct SearchView: View {
    @Query private var books: [Book]
    @Query private var states: [UserBookState]

    @State private var query = ""

    private var hiddenIDs: Set<String> {
        Set(states.filter { $0.status == .hidden }.map(\.bookID))
    }

    private var results: [Book] {
        let visible = books.filter { !hiddenIDs.contains($0.id) }
        return SearchService.search(visible, query: query)
            .sorted { $0.curatorScore > $1.curatorScore }
    }

    var body: some View {
        NavigationStack {
            Group {
                if query.trimmingCharacters(in: .whitespaces).isEmpty {
                    searchPlaceholder
                } else if results.isEmpty {
                    ContentUnavailableView.search(text: query)
                } else {
                    List(results) { book in
                        NavigationLink(value: book) {
                            BookRowView(book: book, highlightQuery: query)
                        }
                    }
                    .listStyle(.plain)
                    .scrollContentBackground(.hidden)
                }
            }
            .background(Color.paperBackground)
            .navigationTitle("검색")
            .navigationDestination(for: Book.self) { book in
                BookDetailView(book: book)
            }
            .searchable(
                text: $query,
                placement: .navigationBarDrawer(displayMode: .always),
                prompt: "제목, 저자, 태그, 요약 — 초성도 OK"
            )
        }
    }

    private var searchPlaceholder: some View {
        VStack(spacing: 16) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 44))
                .foregroundStyle(Color.inkSecondary)
            Text("무엇을 읽을까요?")
                .font(.headline)
                .foregroundStyle(Color.ink)
            Text("제목, 저자, 태그, 요약, 코멘트를 검색합니다.\n\"ㅋㄹㅋㄷ\"처럼 초성만 입력해도 찾을 수 있어요.")
                .font(.subheadline)
                .foregroundStyle(Color.inkSecondary)
                .multilineTextAlignment(.center)
                .lineSpacing(4)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
