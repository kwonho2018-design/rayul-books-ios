import SwiftUI
import UIKit

/// 표지 이미지 뷰. 원격/캐시 이미지를 보여주고,
/// 이미지가 없거나 다운로드에 실패하면 책 제목이 들어간 기본 커버 카드를 보여준다.
struct BookCoverView: View {
    let title: String
    let coverPath: String?
    var width: CGFloat = 100

    @State private var image: UIImage?

    private var height: CGFloat { width * 1.45 }

    var body: some View {
        Group {
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                placeholder
            }
        }
        .frame(width: width, height: height)
        .clipShape(RoundedRectangle(cornerRadius: width * 0.08))
        .shadow(color: .black.opacity(0.18), radius: 5, y: 3)
        .task(id: coverPath) {
            image = await ImageCacheService.shared.image(for: coverPath)
        }
        .accessibilityLabel("\(title) 표지")
    }

    /// 표지가 없어도 아름답게 보이는 기본 커버
    private var placeholder: some View {
        ZStack {
            CoverPalette.gradient(for: title)
            VStack(spacing: width * 0.08) {
                Image(systemName: "book.closed.fill")
                    .font(.system(size: width * 0.2))
                    .foregroundStyle(.white.opacity(0.85))
                Text(title)
                    .font(.system(size: max(11, width * 0.11), weight: .semibold, design: .serif))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .lineLimit(3)
                    .minimumScaleFactor(0.7)
                    .padding(.horizontal, width * 0.1)
            }
            // 책등 느낌의 라인
            HStack {
                Rectangle()
                    .fill(.white.opacity(0.25))
                    .frame(width: max(2, width * 0.025))
                    .padding(.leading, width * 0.07)
                Spacer()
            }
        }
    }
}

/// 태그 칩
struct TagChip: View {
    let text: String
    var isSelected = false

    var body: some View {
        Text("#\(text)")
            .font(.subheadline)
            .foregroundStyle(isSelected ? Color.white : Color.ink)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(isSelected ? Color.warmAccent : Color.chipBackground)
            .clipShape(Capsule())
    }
}

/// 난이도 배지
struct DifficultyBadge: View {
    let difficulty: BookDifficulty

    var body: some View {
        Text(difficulty.label)
            .font(.caption.weight(.semibold))
            .foregroundStyle(Color.warmAccent)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(Color.warmAccent.opacity(0.14))
            .clipShape(Capsule())
    }
}

/// 줄바꿈되는 칩 레이아웃 (태그 목록용)
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > 0, x + size.width > maxWidth {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
        let width = maxWidth.isFinite ? maxWidth : x
        return CGSize(width: width, height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        var y = bounds.minY
        var rowHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > bounds.minX, x + size.width > bounds.maxX {
                x = bounds.minX
                y += rowHeight + spacing
                rowHeight = 0
            }
            subview.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}

/// 섹션 헤더
struct SectionHeader: View {
    let title: String

    var body: some View {
        Text(title)
            .font(.title3.bold())
            .foregroundStyle(Color.ink)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityAddTraits(.isHeader)
    }
}
