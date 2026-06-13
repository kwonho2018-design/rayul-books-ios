import SwiftUI
import SwiftData

struct BookDetailView: View {
    let book: Book

    @Environment(\.modelContext) private var modelContext
    @Query private var books: [Book]
    @Query(sort: \BookCategory.sortOrder) private var categories: [BookCategory]
    @Query private var states: [UserBookState]
    @Query private var notes: [UserNote]

    @State private var showNoteEditor = false
    @State private var showTimer = false

    private var userState: UserBookState? {
        states.first { $0.bookID == book.id }
    }

    private var userNote: UserNote? {
        notes.first { $0.bookID == book.id }
    }

    private var categoryName: String {
        categories.first { $0.id == book.categoryID }?.name ?? book.categoryID
    }

    private var relatedBooks: [Book] {
        book.relatedBookIDs.compactMap { id in books.first { $0.id == id } }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                header
                actionBar

                quoteCard(book.oneLine, icon: "text.quote")

                infoSection(title: "왜 읽어야 하는가") {
                    Text(book.whyRead)
                        .font(.body)
                        .foregroundStyle(Color.ink)
                        .lineSpacing(6)
                }

                if !book.summary.isEmpty {
                    infoSection(title: "핵심 요약") {
                        VStack(alignment: .leading, spacing: 10) {
                            ForEach(Array(book.summary.enumerated()), id: \.offset) { _, point in
                                HStack(alignment: .top, spacing: 10) {
                                    Image(systemName: "checkmark.circle.fill")
                                        .font(.subheadline)
                                        .foregroundStyle(Color.warmAccent)
                                        .padding(.top, 2)
                                    Text(point)
                                        .font(.body)
                                        .foregroundStyle(Color.ink)
                                        .lineSpacing(4)
                                }
                            }
                        }
                    }
                }

                if !book.keyQuotes.isEmpty {
                    infoSection(title: "핵심 문장") {
                        VStack(alignment: .leading, spacing: 12) {
                            ForEach(Array(book.keyQuotes.enumerated()), id: \.offset) { _, quote in
                                quoteCard(quote, icon: "quote.opening")
                            }
                        }
                    }
                }

                if let comment = book.curatorNote, !comment.isEmpty {
                    infoSection(title: "개발자의 코멘트") {
                        Text(comment)
                            .font(.body)
                            .foregroundStyle(Color.ink)
                            .lineSpacing(6)
                            .padding(14)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.paperCard)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                }

                if !book.recommendedFor.isEmpty {
                    infoSection(title: "이런 사람에게 추천") {
                        VStack(alignment: .leading, spacing: 8) {
                            ForEach(Array(book.recommendedFor.enumerated()), id: \.offset) { _, person in
                                Label(person, systemImage: "person")
                                    .font(.body)
                                    .foregroundStyle(Color.ink)
                            }
                        }
                    }
                }

                if let markdown = book.markdownText, !markdown.isEmpty {
                    infoSection(title: "자세한 노트") {
                        MarkdownView(markdown: markdown)
                    }
                }

                if !relatedBooks.isEmpty {
                    infoSection(title: "함께 읽으면 좋은 책") {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(alignment: .top, spacing: 16) {
                                ForEach(relatedBooks) { related in
                                    NavigationLink(value: related) {
                                        BookCardView(book: related)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                }

                if !book.tags.isEmpty {
                    FlowLayout(spacing: 8) {
                        ForEach(book.tags, id: \.self) { tag in
                            TagChip(text: tag)
                        }
                    }
                }

                bookInfoTable
            }
            .padding(20)
        }
        .background(Color.paperBackground)
        .navigationTitle(book.title)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showNoteEditor) {
            NoteEditorView(book: book)
        }
        .sheet(isPresented: $showTimer) {
            ReadingTimerView(book: book)
        }
    }

    // MARK: - 헤더

    private var header: some View {
        HStack(alignment: .top, spacing: 18) {
            BookCoverView(title: book.title, coverPath: book.coverPath, width: 130)

            VStack(alignment: .leading, spacing: 6) {
                Text(book.title)
                    .font(.title2.bold())
                    .foregroundStyle(Color.ink)

                if let subtitle = book.subtitle {
                    Text(subtitle)
                        .font(.subheadline)
                        .foregroundStyle(Color.inkSecondary)
                }

                Text(book.author)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Color.ink)
                    .padding(.top, 2)

                HStack(spacing: 6) {
                    DifficultyBadge(difficulty: book.difficulty)
                    Text("\(book.estimatedReadMinutes)분")
                        .font(.caption)
                        .foregroundStyle(Color.inkSecondary)
                }
                .padding(.top, 4)

                if book.curatorScore > 0 {
                    Label("추천 지수 \(book.curatorScore)", systemImage: "star.fill")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color.warmAccent)
                }
            }
            Spacer(minLength: 0)
        }
    }

    // MARK: - 저장/기록 액션

    private var actionBar: some View {
        HStack(spacing: 12) {
            Menu {
                ForEach(ReadingStatus.allCases) { status in
                    Button {
                        setStatus(status)
                    } label: {
                        Label(status.label, systemImage: status.systemImage)
                    }
                }
                if userState != nil {
                    Divider()
                    Button(role: .destructive) {
                        removeFromLibrary()
                    } label: {
                        Label("저장함에서 제거", systemImage: "trash")
                    }
                }
            } label: {
                Label(userState?.status.label ?? "저장", systemImage: userState?.status.systemImage ?? "plus")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
            }
            .buttonStyle(.borderedProminent)

            Button {
                showNoteEditor = true
            } label: {
                Label("노트", systemImage: "square.and.pencil")
                    .font(.subheadline.weight(.semibold))
                    .padding(.vertical, 10)
                    .padding(.horizontal, 4)
            }
            .buttonStyle(.bordered)

            Button {
                showTimer = true
            } label: {
                Label("타이머", systemImage: "timer")
                    .font(.subheadline.weight(.semibold))
                    .padding(.vertical, 10)
                    .padding(.horizontal, 4)
            }
            .buttonStyle(.bordered)
        }
    }

    private func setStatus(_ status: ReadingStatus) {
        if let state = userState {
            state.status = status
        } else {
            modelContext.insert(UserBookState(bookID: book.id, status: status))
        }
        if status == .finished, let note = userNote, note.finishedAt == nil {
            note.finishedAt = .now
        }
        try? modelContext.save()
    }

    private func removeFromLibrary() {
        if let state = userState {
            modelContext.delete(state)
            try? modelContext.save()
        }
    }

    // MARK: - 보조 뷰

    private func quoteCard(_ text: String, icon: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .foregroundStyle(Color.warmAccent)
            Text(text)
                .font(.body.italic())
                .foregroundStyle(Color.ink)
                .lineSpacing(5)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color.warmAccent.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func infoSection(title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: title)
            content()
        }
    }

    private var bookInfoTable: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionHeader(title: "책 정보")
            Grid(alignment: .leading, horizontalSpacing: 20, verticalSpacing: 8) {
                infoRow("저자", book.author)
                if let publisher = book.publisher { infoRow("출판사", publisher) }
                if let year = book.publishedYear { infoRow("출간연도", String(year)) }
                if let isbn = book.isbn { infoRow("ISBN", isbn) }
                infoRow("카테고리", categoryName)
            }
            .font(.subheadline)
        }
        .padding(.top, 8)
    }

    private func infoRow(_ label: String, _ value: String) -> some View {
        GridRow {
            Text(label).foregroundStyle(Color.inkSecondary)
            Text(value).foregroundStyle(Color.ink)
        }
    }
}
