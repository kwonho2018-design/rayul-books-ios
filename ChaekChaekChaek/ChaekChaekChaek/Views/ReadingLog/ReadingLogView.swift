import SwiftUI
import SwiftData

/// 독서 기록: 통계 + 캘린더 + 세션 목록. 모든 데이터는 기기에만 저장.
struct ReadingLogView: View {
    @Query(sort: \ReadingSession.date, order: .reverse) private var sessions: [ReadingSession]
    @Query private var states: [UserBookState]
    @Query private var books: [Book]

    @State private var displayedMonth: Date = .now

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                statsRow
                ReadingCalendarView(month: $displayedMonth, sessions: sessions)
                sessionList
            }
            .padding(20)
        }
        .background(Color.paperBackground)
    }

    private var statsRow: some View {
        let stats = ReadingProgressService.stats(sessions: sessions, states: states)
        return HStack(spacing: 12) {
            StatCard(value: "\(stats.finishedCount)", label: "다 읽은 책")
            StatCard(value: "\(stats.totalMinutes)", label: "총 독서(분)")
            StatCard(value: "\(stats.streakDays)", label: "연속 일수")
        }
    }

    @ViewBuilder
    private var sessionList: some View {
        if sessions.isEmpty {
            ContentUnavailableView(
                "독서 기록이 없어요",
                systemImage: "timer",
                description: Text("책 상세 화면에서 타이머로 독서 시간을 기록해 보세요.")
            )
            .padding(.top, 20)
        } else {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "최근 기록")
                ForEach(sessions.prefix(20)) { session in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(bookTitle(for: session.bookID))
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(Color.ink)
                            Text(session.date.formatted(date: .abbreviated, time: .shortened))
                                .font(.caption)
                                .foregroundStyle(Color.inkSecondary)
                        }
                        Spacer()
                        Text("\(session.minutes)분")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Color.warmAccent)
                    }
                    .padding(12)
                    .background(Color.paperCard)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                }
            }
        }
    }

    private func bookTitle(for bookID: String) -> String {
        books.first { $0.id == bookID }?.title ?? bookID
    }
}

private struct StatCard: View {
    let value: String
    let label: String

    var body: some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.title2.bold())
                .foregroundStyle(Color.warmAccent)
            Text(label)
                .font(.caption)
                .foregroundStyle(Color.inkSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(Color.paperCard)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(label) \(value)")
    }
}

/// 독서 캘린더: 기록이 있는 날에 점을 표시한다.
struct ReadingCalendarView: View {
    @Binding var month: Date
    let sessions: [ReadingSession]

    private let calendar = Calendar.current
    private let weekdaySymbols = ["일", "월", "화", "수", "목", "금", "토"]

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Button {
                    move(by: -1)
                } label: {
                    Image(systemName: "chevron.left")
                }
                .accessibilityLabel("이전 달")

                Spacer()
                Text(month.formatted(.dateTime.year().month(.wide)))
                    .font(.headline)
                    .foregroundStyle(Color.ink)
                Spacer()

                Button {
                    move(by: 1)
                } label: {
                    Image(systemName: "chevron.right")
                }
                .accessibilityLabel("다음 달")
            }

            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 8) {
                ForEach(weekdaySymbols, id: \.self) { symbol in
                    Text(symbol)
                        .font(.caption2)
                        .foregroundStyle(Color.inkSecondary)
                }

                ForEach(0..<leadingBlanks, id: \.self) { _ in
                    Text("")
                }

                ForEach(1...daysInMonth, id: \.self) { day in
                    VStack(spacing: 3) {
                        Text("\(day)")
                            .font(.callout)
                            .foregroundStyle(isToday(day) ? Color.warmAccent : Color.ink)
                            .fontWeight(isToday(day) ? .bold : .regular)
                        Circle()
                            .fill(sessionDays.contains(day) ? Color.warmAccent : Color.clear)
                            .frame(width: 5, height: 5)
                    }
                    .accessibilityLabel(sessionDays.contains(day) ? "\(day)일, 독서 기록 있음" : "\(day)일")
                }
            }
        }
        .padding(16)
        .background(Color.paperCard)
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private var sessionDays: Set<Int> {
        ReadingProgressService.sessionDays(in: month, sessions: sessions)
    }

    private var daysInMonth: Int {
        calendar.range(of: .day, in: .month, for: month)?.count ?? 30
    }

    private var leadingBlanks: Int {
        let components = calendar.dateComponents([.year, .month], from: month)
        guard let firstDay = calendar.date(from: components) else { return 0 }
        return calendar.component(.weekday, from: firstDay) - 1
    }

    private func isToday(_ day: Int) -> Bool {
        let today = Date.now
        return calendar.isDate(month, equalTo: today, toGranularity: .month)
            && calendar.component(.day, from: today) == day
    }

    private func move(by value: Int) {
        if let newMonth = calendar.date(byAdding: .month, value: value, to: month) {
            month = newMonth
        }
    }
}
