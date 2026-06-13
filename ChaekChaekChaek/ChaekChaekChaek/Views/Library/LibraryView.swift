import SwiftUI
import SwiftData

/// 저장함 + 독서 기록 탭.
struct LibraryView: View {
    enum Mode: String, CaseIterable, Identifiable {
        case shelf = "저장함"
        case log = "독서 기록"
        var id: String { rawValue }
    }

    @State private var mode: Mode = .shelf

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("보기", selection: $mode) {
                    ForEach(Mode.allCases) { mode in
                        Text(mode.rawValue).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 20)
                .padding(.bottom, 8)

                switch mode {
                case .shelf: ShelfView()
                case .log: ReadingLogView()
                }
            }
            .background(Color.paperBackground)
            .navigationTitle("내 서재")
            .navigationDestination(for: Book.self) { book in
                BookDetailView(book: book)
            }
        }
    }
}

/// 저장함: 상태별 필터로 보는 내 책들.
private struct ShelfView: View {
    @Query private var books: [Book]
    @Query(sort: \UserBookState.savedAt, order: .reverse) private var states: [UserBookState]

    @State private var filter: ReadingStatus?

    private var filteredStates: [UserBookState] {
        guard let filter else {
            // 전체 보기에서는 숨긴 책 제외
            return states.filter { $0.status != .hidden }
        }
        return states.filter { $0.status == filter }
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    Button {
                        filter = nil
                    } label: {
                        TagChip(text: "전체", isSelected: filter == nil)
                    }
                    .buttonStyle(.plain)

                    ForEach(ReadingStatus.allCases) { status in
                        Button {
                            filter = status
                        } label: {
                            TagChip(text: status.label, isSelected: filter == status)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 8)
            }

            if filteredStates.isEmpty {
                ContentUnavailableView(
                    "저장한 책이 없어요",
                    systemImage: "bookmark",
                    description: Text("책 상세 화면에서 저장 버튼을 눌러 보세요.")
                )
                .frame(maxHeight: .infinity)
            } else {
                List {
                    ForEach(filteredStates, id: \.bookID) { state in
                        if let book = books.first(where: { $0.id == state.bookID }) {
                            NavigationLink(value: book) {
                                HStack {
                                    BookRowView(book: book)
                                    Spacer(minLength: 0)
                                    Image(systemName: state.status.systemImage)
                                        .foregroundStyle(Color.warmAccent)
                                        .accessibilityLabel(state.status.label)
                                }
                            }
                        }
                    }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
            }
        }
    }
}
