import Foundation

struct ReadingStats {
    let totalMinutes: Int
    let sessionCount: Int
    let finishedCount: Int
    let streakDays: Int
}

/// 독서 기록 통계와 캘린더 데이터를 계산하는 순수 함수 모음.
enum ReadingProgressService {

    static func stats(sessions: [ReadingSession], states: [UserBookState]) -> ReadingStats {
        ReadingStats(
            totalMinutes: sessions.reduce(0) { $0 + $1.minutes },
            sessionCount: sessions.count,
            finishedCount: states.filter { $0.status == .finished }.count,
            streakDays: currentStreak(sessions: sessions)
        )
    }

    /// 오늘(또는 어제)부터 거꾸로 이어지는 연속 독서 일수
    static func currentStreak(sessions: [ReadingSession], calendar: Calendar = .current, today: Date = .now) -> Int {
        let days = Set(sessions.map { calendar.startOfDay(for: $0.date) })
        guard !days.isEmpty else { return 0 }

        var cursor = calendar.startOfDay(for: today)
        // 오늘 기록이 없으면 어제부터 센다
        if !days.contains(cursor) {
            guard let yesterday = calendar.date(byAdding: .day, value: -1, to: cursor),
                  days.contains(yesterday)
            else { return 0 }
            cursor = yesterday
        }

        var streak = 0
        while days.contains(cursor) {
            streak += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: cursor) else { break }
            cursor = previous
        }
        return streak
    }

    /// 해당 월에서 독서 기록이 있는 일(day) 집합 (캘린더 점 표시용)
    static func sessionDays(in month: Date, sessions: [ReadingSession], calendar: Calendar = .current) -> Set<Int> {
        let target = calendar.dateComponents([.year, .month], from: month)
        var days: Set<Int> = []
        for session in sessions {
            let components = calendar.dateComponents([.year, .month, .day], from: session.date)
            if components.year == target.year, components.month == target.month, let day = components.day {
                days.insert(day)
            }
        }
        return days
    }

    /// 특정 날짜의 총 독서 분
    static func minutes(on date: Date, sessions: [ReadingSession], calendar: Calendar = .current) -> Int {
        sessions
            .filter { calendar.isDate($0.date, inSameDayAs: date) }
            .reduce(0) { $0 + $1.minutes }
    }
}
