import SwiftUI
import SwiftData

/// 컬렉션 전체 목록
struct CollectionsView: View {
    @Query(sort: \BookCollection.sortOrder) private var collections: [BookCollection]

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 16) {
                ForEach(collections) { collection in
                    NavigationLink(value: collection) {
                        VStack(alignment: .leading, spacing: 8) {
                            CollectionCardView(collection: collection)
                                .frame(maxWidth: .infinity)
                            if !collection.about.isEmpty {
                                Text(collection.about)
                                    .font(.subheadline)
                                    .foregroundStyle(Color.inkSecondary)
                                    .lineLimit(2)
                                    .multilineTextAlignment(.leading)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }

                if collections.isEmpty {
                    ContentUnavailableView(
                        "컬렉션이 없어요",
                        systemImage: "square.stack",
                        description: Text("동기화하면 큐레이션 컬렉션이 도착합니다.")
                    )
                    .padding(.top, 60)
                }
            }
            .padding(20)
        }
        .background(Color.paperBackground)
        .navigationTitle("컬렉션")
        .navigationDestination(for: BookCollection.self) { collection in
            CollectionDetailView(collection: collection)
        }
    }
}

/// 컬렉션 상세: 설명 + 소속 책 목록
struct CollectionDetailView: View {
    let collection: BookCollection
    @Query private var books: [Book]

    private var collectionBooks: [Book] {
        collection.bookIDs.compactMap { id in books.first { $0.id == id } }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                ZStack(alignment: .bottomLeading) {
                    CoverPalette.gradient(for: collection.id)
                        .frame(height: 160)
                    LinearGradient(colors: [.clear, .black.opacity(0.5)], startPoint: .top, endPoint: .bottom)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(collection.title)
                            .font(.title2.bold())
                            .foregroundStyle(.white)
                        Text("\(collectionBooks.count)권의 책")
                            .font(.subheadline)
                            .foregroundStyle(.white.opacity(0.85))
                    }
                    .padding(16)
                }
                .clipShape(RoundedRectangle(cornerRadius: 16))

                if !collection.about.isEmpty {
                    Text(collection.about)
                        .font(.body)
                        .foregroundStyle(Color.ink)
                        .lineSpacing(6)
                }

                VStack(spacing: 4) {
                    ForEach(collectionBooks) { book in
                        NavigationLink(value: book) {
                            BookRowView(book: book)
                        }
                        .buttonStyle(.plain)
                        Divider()
                    }
                }
            }
            .padding(20)
        }
        .background(Color.paperBackground)
        .navigationTitle(collection.title)
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(for: Book.self) { book in
            BookDetailView(book: book)
        }
    }
}
