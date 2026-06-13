import Foundation
import SwiftUI

/// 한글 초성 검색 유틸리티.
/// "ㅋㄹㅋㄷ" → "클린 코드" 매칭을 지원한다.
enum HangulMatcher {
    static let chosungs: [Character] = [
        "ㄱ", "ㄲ", "ㄴ", "ㄷ", "ㄸ", "ㄹ", "ㅁ", "ㅂ", "ㅃ", "ㅅ",
        "ㅆ", "ㅇ", "ㅈ", "ㅉ", "ㅊ", "ㅋ", "ㅌ", "ㅍ", "ㅎ"
    ]

    /// 쿼리가 전부 초성(+공백)으로만 이루어졌는지
    static func isChosungQuery(_ query: String) -> Bool {
        let trimmed = query.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return false }
        return trimmed.allSatisfy { chosungs.contains($0) || $0 == " " }
    }

    /// 한글 음절이면 초성을, 아니면 원래 문자를 반환
    static func chosung(of character: Character) -> Character {
        guard let scalar = character.unicodeScalars.first,
              (0xAC00...0xD7A3).contains(scalar.value)
        else { return character }
        let index = Int((scalar.value - 0xAC00) / 588)
        return chosungs[index]
    }

    static func chosungString(_ text: String) -> String {
        String(text.map { chosung(of: $0) })
    }

    static func contains(_ text: String, chosungQuery: String) -> Bool {
        chosungString(text).contains(chosungQuery)
    }

    /// 초성 쿼리가 매칭된 원문 범위 (하이라이트용).
    /// chosungString은 문자 단위 1:1 매핑이라 오프셋이 그대로 대응한다.
    static func range(of chosungQuery: String, in text: String) -> Range<String.Index>? {
        let mapped = chosungString(text)
        guard let mappedRange = mapped.range(of: chosungQuery) else { return nil }
        let start = mapped.distance(from: mapped.startIndex, to: mappedRange.lowerBound)
        let length = mapped.distance(from: mappedRange.lowerBound, to: mappedRange.upperBound)
        guard let lower = text.index(text.startIndex, offsetBy: start, limitedBy: text.endIndex),
              let upper = text.index(lower, offsetBy: length, limitedBy: text.endIndex)
        else { return nil }
        return lower..<upper
    }
}

/// 제목/저자/태그/요약/코멘트 전체 검색 + 초성 검색 + 하이라이트.
enum SearchService {

    /// 책이 가진 검색 대상 텍스트 모음
    static func searchableFields(of book: Book) -> [String] {
        var fields = [book.title, book.author, book.oneLine, book.whyRead]
        if let subtitle = book.subtitle { fields.append(subtitle) }
        if let note = book.curatorNote { fields.append(note) }
        fields.append(contentsOf: book.tags)
        fields.append(contentsOf: book.summary)
        fields.append(contentsOf: book.keyQuotes)
        return fields
    }

    static func matches(_ book: Book, query: String) -> Bool {
        let trimmed = query.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return true }

        if HangulMatcher.isChosungQuery(trimmed) {
            return searchableFields(of: book).contains {
                HangulMatcher.contains($0, chosungQuery: trimmed)
            }
        }
        return searchableFields(of: book).contains {
            $0.localizedCaseInsensitiveContains(trimmed)
        }
    }

    static func search(_ books: [Book], query: String) -> [Book] {
        books.filter { matches($0, query: query) }
    }

    /// 검색어가 매칭된 부분을 강조한 AttributedString을 만든다.
    static func highlight(_ text: String, query: String) -> AttributedString {
        var attributed = AttributedString(text)
        let trimmed = query.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return attributed }

        let range: Range<String.Index>? = if HangulMatcher.isChosungQuery(trimmed) {
            HangulMatcher.range(of: trimmed, in: text)
        } else {
            text.range(of: trimmed, options: [.caseInsensitive, .diacriticInsensitive])
        }

        if let range, let attrRange = Range(range, in: attributed) {
            attributed[attrRange].foregroundColor = .warmAccent
            attributed[attrRange].font = .body.bold()
        }
        return attributed
    }

    /// 검색 결과 행에 보여줄 매칭 스니펫 (제목/저자 외 필드에서 매칭된 경우)
    static func matchedSnippet(of book: Book, query: String) -> String? {
        let trimmed = query.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return nil }

        let secondaryFields = [book.oneLine, book.whyRead]
            + book.summary + book.keyQuotes
            + (book.curatorNote.map { [$0] } ?? [])

        for field in secondaryFields {
            let matched = HangulMatcher.isChosungQuery(trimmed)
                ? HangulMatcher.contains(field, chosungQuery: trimmed)
                : field.localizedCaseInsensitiveContains(trimmed)
            if matched { return field }
        }
        return nil
    }
}
