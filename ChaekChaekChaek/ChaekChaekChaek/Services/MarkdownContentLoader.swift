import Foundation
import SwiftUI

/// Markdown 텍스트를 네이티브 SwiftUI 블록으로 파싱한다.
/// WebView/JavaScript는 사용하지 않는다. (App Store 가이드라인 및 보안 요구사항)
enum MarkdownBlock: Identifiable {
    case heading(level: Int, text: AttributedString)
    case paragraph(AttributedString)
    case bulletList([AttributedString])
    case quote(AttributedString)
    case divider

    var id: UUID { UUID() }
}

enum MarkdownContentLoader {

    /// Markdown 원문 → 블록 배열
    static func parse(_ markdown: String) -> [MarkdownBlock] {
        var blocks: [MarkdownBlock] = []
        var paragraphBuffer: [String] = []
        var bulletBuffer: [String] = []
        var quoteBuffer: [String] = []

        func flushParagraph() {
            guard !paragraphBuffer.isEmpty else { return }
            blocks.append(.paragraph(inline(paragraphBuffer.joined(separator: " "))))
            paragraphBuffer.removeAll()
        }
        func flushBullets() {
            guard !bulletBuffer.isEmpty else { return }
            blocks.append(.bulletList(bulletBuffer.map(inline)))
            bulletBuffer.removeAll()
        }
        func flushQuote() {
            guard !quoteBuffer.isEmpty else { return }
            blocks.append(.quote(inline(quoteBuffer.joined(separator: " "))))
            quoteBuffer.removeAll()
        }
        func flushAll() {
            flushParagraph(); flushBullets(); flushQuote()
        }

        for rawLine in markdown.components(separatedBy: .newlines) {
            let line = rawLine.trimmingCharacters(in: .whitespaces)

            if line.isEmpty {
                flushAll()
            } else if line.hasPrefix("#") {
                flushAll()
                let level = line.prefix(while: { $0 == "#" }).count
                let text = line.drop(while: { $0 == "#" }).trimmingCharacters(in: .whitespaces)
                blocks.append(.heading(level: min(level, 3), text: inline(text)))
            } else if line == "---" || line == "***" {
                flushAll()
                blocks.append(.divider)
            } else if line.hasPrefix("- ") || line.hasPrefix("* ") {
                flushParagraph(); flushQuote()
                bulletBuffer.append(String(line.dropFirst(2)))
            } else if line.hasPrefix("> ") {
                flushParagraph(); flushBullets()
                quoteBuffer.append(String(line.dropFirst(2)))
            } else if line.hasPrefix(">") {
                flushParagraph(); flushBullets()
                quoteBuffer.append(String(line.dropFirst(1)))
            } else {
                flushBullets(); flushQuote()
                paragraphBuffer.append(line)
            }
        }
        flushAll()
        return blocks
    }

    /// 인라인 마크다운(굵게, 기울임, 코드)을 AttributedString으로 변환
    static func inline(_ text: String) -> AttributedString {
        let options = AttributedString.MarkdownParsingOptions(
            interpretedSyntax: .inlineOnlyPreservingWhitespace
        )
        return (try? AttributedString(markdown: text, options: options)) ?? AttributedString(text)
    }
}

/// 파싱된 Markdown 블록을 읽기 편한 타이포그래피로 렌더링한다.
struct MarkdownView: View {
    let markdown: String

    var body: some View {
        let blocks = MarkdownContentLoader.parse(markdown)
        VStack(alignment: .leading, spacing: 16) {
            ForEach(blocks) { block in
                blockView(block)
            }
        }
    }

    @ViewBuilder
    private func blockView(_ block: MarkdownBlock) -> some View {
        switch block {
        case .heading(let level, let text):
            Text(text)
                .font(level == 1 ? .title2.bold() : level == 2 ? .title3.bold() : .headline)
                .foregroundStyle(Color.ink)
                .padding(.top, 8)

        case .paragraph(let text):
            Text(text)
                .font(.body)
                .foregroundStyle(Color.ink)
                .lineSpacing(6)

        case .bulletList(let items):
            VStack(alignment: .leading, spacing: 8) {
                ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                    HStack(alignment: .top, spacing: 8) {
                        Text("•").foregroundStyle(Color.warmAccent)
                        Text(item)
                            .font(.body)
                            .foregroundStyle(Color.ink)
                            .lineSpacing(4)
                    }
                }
            }

        case .quote(let text):
            HStack(spacing: 12) {
                RoundedRectangle(cornerRadius: 2)
                    .fill(Color.warmAccent)
                    .frame(width: 3)
                Text(text)
                    .font(.body.italic())
                    .foregroundStyle(Color.inkSecondary)
                    .lineSpacing(4)
            }
            .padding(.vertical, 4)

        case .divider:
            Divider()
        }
    }
}
