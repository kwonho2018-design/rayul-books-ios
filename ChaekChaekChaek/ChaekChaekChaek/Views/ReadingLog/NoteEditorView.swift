import SwiftUI
import SwiftData

/// 독서 노트 편집: 별점, 시작/완료일, 메모, 인상 깊은 문장.
struct NoteEditorView: View {
    let book: Book

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query private var notes: [UserNote]

    @State private var rating = 0
    @State private var memo = ""
    @State private var quotes: [String] = []
    @State private var newQuote = ""
    @State private var hasStartDate = false
    @State private var startedAt: Date = .now
    @State private var hasFinishDate = false
    @State private var finishedAt: Date = .now

    private var existingNote: UserNote? {
        notes.first { $0.bookID == book.id }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("별점") {
                    HStack(spacing: 8) {
                        ForEach(1...5, id: \.self) { star in
                            Button {
                                rating = (rating == star) ? 0 : star
                            } label: {
                                Image(systemName: star <= rating ? "star.fill" : "star")
                                    .font(.title3)
                                    .foregroundStyle(Color.warmAccent)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("\(star)점")
                        }
                    }
                }

                Section("기간") {
                    Toggle("시작일 기록", isOn: $hasStartDate)
                    if hasStartDate {
                        DatePicker("시작일", selection: $startedAt, displayedComponents: .date)
                    }
                    Toggle("완료일 기록", isOn: $hasFinishDate)
                    if hasFinishDate {
                        DatePicker("완료일", selection: $finishedAt, displayedComponents: .date)
                    }
                }

                Section("메모") {
                    TextEditor(text: $memo)
                        .frame(minHeight: 100)
                }

                Section("인상 깊은 문장") {
                    ForEach(Array(quotes.enumerated()), id: \.offset) { index, quote in
                        Text(quote)
                    }
                    .onDelete { quotes.remove(atOffsets: $0) }

                    HStack {
                        TextField("문장 추가", text: $newQuote, axis: .vertical)
                        Button {
                            let trimmed = newQuote.trimmingCharacters(in: .whitespacesAndNewlines)
                            guard !trimmed.isEmpty else { return }
                            quotes.append(trimmed)
                            newQuote = ""
                        } label: {
                            Image(systemName: "plus.circle.fill")
                        }
                        .accessibilityLabel("문장 추가")
                    }
                }
            }
            .navigationTitle(book.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("취소") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("저장") { save() }
                }
            }
            .onAppear(perform: load)
        }
    }

    private func load() {
        guard let note = existingNote else { return }
        rating = note.rating
        memo = note.memo
        quotes = note.quotes
        if let started = note.startedAt {
            hasStartDate = true
            startedAt = started
        }
        if let finished = note.finishedAt {
            hasFinishDate = true
            finishedAt = finished
        }
    }

    private func save() {
        let note = existingNote ?? {
            let fresh = UserNote(bookID: book.id)
            modelContext.insert(fresh)
            return fresh
        }()
        note.rating = rating
        note.memo = memo
        note.quotes = quotes
        note.startedAt = hasStartDate ? startedAt : nil
        note.finishedAt = hasFinishDate ? finishedAt : nil
        note.updatedAt = .now
        try? modelContext.save()
        dismiss()
    }
}

/// 독서 타이머: 시작/일시정지 후 저장하면 ReadingSession이 쌓인다.
struct ReadingTimerView: View {
    let book: Book

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var isRunning = false
    @State private var accumulated: TimeInterval = 0
    @State private var startedAt: Date?

    private var elapsed: TimeInterval {
        accumulated + (startedAt.map { Date.now.timeIntervalSince($0) } ?? 0)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 32) {
                Text(book.title)
                    .font(.headline)
                    .foregroundStyle(Color.inkSecondary)
                    .padding(.top, 32)

                TimelineView(.periodic(from: .now, by: 1)) { _ in
                    Text(timeString(elapsed))
                        .font(.system(size: 56, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(Color.ink)
                }

                HStack(spacing: 20) {
                    Button {
                        toggle()
                    } label: {
                        Label(isRunning ? "일시정지" : "시작", systemImage: isRunning ? "pause.fill" : "play.fill")
                            .font(.headline)
                            .frame(width: 130)
                            .padding(.vertical, 8)
                    }
                    .buttonStyle(.borderedProminent)

                    Button {
                        saveSession()
                    } label: {
                        Label("기록 저장", systemImage: "checkmark")
                            .font(.headline)
                            .frame(width: 130)
                            .padding(.vertical, 8)
                    }
                    .buttonStyle(.bordered)
                    .disabled(elapsed < 60)
                }

                Text("1분 이상 읽으면 저장할 수 있어요.")
                    .font(.caption)
                    .foregroundStyle(Color.inkSecondary)

                Spacer()
            }
            .padding(20)
            .background(Color.paperBackground)
            .navigationTitle("독서 타이머")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("닫기") { dismiss() }
                }
            }
        }
    }

    private func toggle() {
        if isRunning {
            accumulated = elapsed
            startedAt = nil
        } else {
            startedAt = .now
        }
        isRunning.toggle()
    }

    private func saveSession() {
        let minutes = Int(elapsed / 60)
        guard minutes >= 1 else { return }
        modelContext.insert(ReadingSession(bookID: book.id, minutes: minutes))
        try? modelContext.save()
        dismiss()
    }

    private func timeString(_ interval: TimeInterval) -> String {
        let total = Int(interval)
        return String(format: "%02d:%02d:%02d", total / 3600, (total % 3600) / 60, total % 60)
    }
}
