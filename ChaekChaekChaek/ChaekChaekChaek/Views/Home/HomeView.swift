import SwiftUI
import SwiftData

struct HomeView: View {
    @Query private var books: [Book]
    @Query(sort: \BookCollection.sortOrder) private var collections: [BookCollection]
    @Query private var states: [UserBookState]
    @Environment(ContentSyncService.self) private var syncService

    @State private var viewModel = HomeViewModel()

    private var hiddenIDs: Set<String> {
        Set(states.filter { $0.status == .hidden }.map(\.bookID))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    syncStatusLine

                    if books.isEmpty {
                        ContentUnavailableView(
                            "아직 책이 없어요",
                            systemImage: "books.vertical",
                            description: Text("네트워크 연결 후 설정에서 동기화해 보세요.")
                        )
                        .padding(.top, 60)
                    } else {
                        todaysBookSection
                        insightSection
                        recentSection
                        collectionsSection
                        tagsSection
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 32)
            }
            .background(Color.paperBackground)
            .navigationTitle("RAYUL BOOKS")
            .navigationDestination(for: Book.self) { book in
                BookDetailView(book: book)
            }
            .navigationDestination(for: BookCollection.self) { collection in
                CollectionDetailView(collection: collection)
            }
            .refreshable {
                await syncService.sync(context: modelContext, force: false)
            }
        }
    }

    @Environment(\.modelContext) private var modelContext

    // MARK: - 섹션

    private var syncStatusLine: some View {
        HStack(spacing: 6) {
            if syncService.isShowingOfflineContent {
                Image(systemName: "wifi.slash")
                Text("오프라인 콘텐츠 표시 중")
            } else if let lastSynced = syncService.lastSyncedAt {
                Image(systemName: "checkmark.circle")
                Text("마지막 동기화 \(lastSynced.formatted(date: .omitted, time: .shortened))")
            } else if syncService.phase == .syncing {
                ProgressView().controlSize(.mini)
                Text("동기화 중…")
            }
        }
        .font(.caption)
        .foregroundStyle(Color.inkSecondary)
    }

    @ViewBuilder
    private var todaysBookSection: some View {
        if let book = viewModel.todaysBook(from: books, hiddenIDs: hiddenIDs) {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "오늘의 책")
                NavigationLink(value: book) {
                    HStack(alignment: .top, spacing: 16) {
                        BookCoverView(title: book.title, coverPath: book.coverPath, width: 96)
                        VStack(alignment: .leading, spacing: 8) {
                            Text(book.title)
                                .font(.title3.bold())
                                .foregroundStyle(Color.ink)
                                .multilineTextAlignment(.leading)
                            Text(book.author)
                                .font(.subheadline)
                                .foregroundStyle(Color.inkSecondary)
                            Text(book.oneLine)
                                .font(.subheadline)
                                .foregroundStyle(Color.ink.opacity(0.85))
                                .lineLimit(3)
                                .lineSpacing(3)
                                .multilineTextAlignment(.leading)
                            DifficultyBadge(difficulty: book.difficulty)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(16)
                    .background(Color.paperCard)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .shadow(color: .black.opacity(0.06), radius: 8, y: 4)
                }
                .buttonStyle(.plain)
            }
        }
    }

    @ViewBuilder
    private var insightSection: some View {
        if let insight = viewModel.todaysInsight(from: books) {
            NavigationLink(value: insight.book) {
                VStack(alignment: .leading, spacing: 10) {
                    Image(systemName: "quote.opening")
                        .foregroundStyle(Color.warmAccent)
                    Text(insight.quote)
                        .font(.body.italic())
                        .foregroundStyle(Color.ink)
                        .lineSpacing(5)
                        .multilineTextAlignment(.leading)
                    Text("— \(insight.book.title)")
                        .font(.caption)
                        .foregroundStyle(Color.inkSecondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
                .background(Color.warmAccent.opacity(0.08))
                .clipShape(RoundedRectangle(cornerRadius: 16))
            }
            .buttonStyle(.plain)
        }
    }

    @ViewBuilder
    private var recentSection: some View {
        let recent = viewModel.recentBooks(from: books, hiddenIDs: hiddenIDs)
        if !recent.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "최근 추가된 책")
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .top, spacing: 16) {
                        ForEach(recent) { book in
                            NavigationLink(value: book) {
                                BookCardView(book: book)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var collectionsSection: some View {
        if !collections.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    SectionHeader(title: "추천 컬렉션")
                    NavigationLink("전체 보기") {
                        CollectionsView()
                    }
                    .font(.subheadline)
                }
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 14) {
                        ForEach(collections) { collection in
                            NavigationLink(value: collection) {
                                CollectionCardView(collection: collection)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var tagsSection: some View {
        let tags = viewModel.popularTags(from: books)
        if !tags.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "인기 태그")
                FlowLayout(spacing: 8) {
                    ForEach(tags, id: \.self) { tag in
                        NavigationLink {
                            TaggedBooksView(tag: tag)
                        } label: {
                            TagChip(text: tag)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }
}

/// 컬렉션 카드 (홈/컬렉션 화면 공용)
struct CollectionCardView: View {
    let collection: BookCollection

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            CoverPalette.gradient(for: collection.id)
                .frame(width: 210, height: 120)
            LinearGradient(colors: [.clear, .black.opacity(0.45)], startPoint: .top, endPoint: .bottom)
            VStack(alignment: .leading, spacing: 4) {
                Text(collection.title)
                    .font(.headline)
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.leading)
                Text("\(collection.bookIDs.count)권")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.85))
            }
            .padding(12)
        }
        .frame(width: 210, height: 120)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .accessibilityLabel("\(collection.title) 컬렉션, \(collection.bookIDs.count)권")
    }
}

/// 태그를 눌렀을 때 보여줄 필터된 목록
struct TaggedBooksView: View {
    let tag: String
    @Query private var books: [Book]
    @Query private var states: [UserBookState]

    var body: some View {
        let hidden = Set(states.filter { $0.status == .hidden }.map(\.bookID))
        let filtered = books
            .filter { $0.tags.contains(tag) && !hidden.contains($0.id) }
            .sorted { $0.createdAt > $1.createdAt }

        List(filtered) { book in
            NavigationLink(value: book) {
                BookRowView(book: book)
            }
        }
        .listStyle(.plain)
        .navigationTitle("#\(tag)")
        .navigationBarTitleDisplayMode(.inline)
    }
}
