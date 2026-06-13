import SwiftUI
import SwiftData

/// 전체 책 목록: 검색 + 카테고리/태그/난이도 필터 + 정렬.
struct BookListView: View {
    @Query private var books: [Book]
    @Query(sort: \BookCategory.sortOrder) private var categories: [BookCategory]
    @Query private var states: [UserBookState]

    @State private var viewModel = BookListViewModel()
    @State private var showFilterSheet = false

    private var hiddenIDs: Set<String> {
        Set(states.filter { $0.status == .hidden }.map(\.bookID))
    }

    var body: some View {
        NavigationStack {
            let filtered = viewModel.apply(to: books, hiddenIDs: hiddenIDs)

            List {
                if viewModel.hasActiveFilters {
                    activeFiltersRow
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                }

                ForEach(filtered) { book in
                    NavigationLink(value: book) {
                        BookRowView(book: book, highlightQuery: viewModel.searchText)
                    }
                }

                if filtered.isEmpty {
                    ContentUnavailableView.search(text: viewModel.searchText)
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                }
            }
            .listStyle(.plain)
            .background(Color.paperBackground)
            .scrollContentBackground(.hidden)
            .navigationTitle("책장")
            .navigationDestination(for: Book.self) { book in
                BookDetailView(book: book)
            }
            .searchable(text: $viewModel.searchText, prompt: "제목, 저자, 태그 (초성 검색 가능)")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    sortMenu
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showFilterSheet = true
                    } label: {
                        Image(systemName: viewModel.hasActiveFilters
                              ? "line.3.horizontal.decrease.circle.fill"
                              : "line.3.horizontal.decrease.circle")
                    }
                    .accessibilityLabel("필터")
                }
            }
            .sheet(isPresented: $showFilterSheet) {
                FilterSheet(viewModel: viewModel, categories: categories, allTags: viewModel.allTags(in: books))
                    .presentationDetents([.medium, .large])
            }
        }
    }

    private var sortMenu: some View {
        Menu {
            Picker("정렬", selection: $viewModel.sortOption) {
                ForEach(BookSortOption.allCases) { option in
                    Text(option.rawValue).tag(option)
                }
            }
        } label: {
            Image(systemName: "arrow.up.arrow.down")
        }
        .accessibilityLabel("정렬: \(viewModel.sortOption.rawValue)")
    }

    private var activeFiltersRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                if let categoryID = viewModel.selectedCategoryID,
                   let category = categories.first(where: { $0.id == categoryID }) {
                    TagChip(text: category.name, isSelected: true)
                }
                if let difficulty = viewModel.selectedDifficulty {
                    TagChip(text: difficulty.label, isSelected: true)
                }
                ForEach(Array(viewModel.selectedTags).sorted(), id: \.self) { tag in
                    TagChip(text: tag, isSelected: true)
                }
                Button("초기화") {
                    viewModel.resetFilters()
                }
                .font(.subheadline)
            }
        }
    }
}

/// 카테고리 / 난이도 / 태그 필터 시트
private struct FilterSheet: View {
    @Bindable var viewModel: BookListViewModel
    let categories: [BookCategory]
    let allTags: [String]

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("카테고리") {
                    Picker("카테고리", selection: $viewModel.selectedCategoryID) {
                        Text("전체").tag(String?.none)
                        ForEach(categories) { category in
                            Text("\(category.emoji ?? "") \(category.name)")
                                .tag(String?.some(category.id))
                        }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                }

                Section("난이도") {
                    Picker("난이도", selection: $viewModel.selectedDifficulty) {
                        Text("전체").tag(BookDifficulty?.none)
                        ForEach(BookDifficulty.allCases) { difficulty in
                            Text(difficulty.label).tag(BookDifficulty?.some(difficulty))
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section("태그") {
                    FlowLayout(spacing: 8) {
                        ForEach(allTags, id: \.self) { tag in
                            Button {
                                viewModel.toggleTag(tag)
                            } label: {
                                TagChip(text: tag, isSelected: viewModel.selectedTags.contains(tag))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
            .navigationTitle("필터")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("초기화") { viewModel.resetFilters() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("완료") { dismiss() }
                }
            }
        }
    }
}
