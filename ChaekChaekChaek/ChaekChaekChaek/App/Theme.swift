import SwiftUI
import UIKit

/// 종이 / 잉크 / 따뜻한 조명 컨셉의 컬러 팔레트.
/// 라이트·다크 모드를 모두 지원한다.
extension Color {
    init(light: UIColor, dark: UIColor) {
        self.init(uiColor: UIColor { trait in
            trait.userInterfaceStyle == .dark ? dark : light
        })
    }

    /// 배경: 미색 종이 느낌
    static let paperBackground = Color(
        light: UIColor(red: 0.980, green: 0.961, blue: 0.925, alpha: 1),
        dark: UIColor(red: 0.090, green: 0.085, blue: 0.080, alpha: 1)
    )

    /// 카드 배경
    static let paperCard = Color(
        light: UIColor(red: 1.000, green: 0.992, blue: 0.973, alpha: 1),
        dark: UIColor(red: 0.145, green: 0.137, blue: 0.130, alpha: 1)
    )

    /// 본문 잉크 색
    static let ink = Color(
        light: UIColor(red: 0.165, green: 0.145, blue: 0.125, alpha: 1),
        dark: UIColor(red: 0.930, green: 0.910, blue: 0.880, alpha: 1)
    )

    /// 보조 잉크 색
    static let inkSecondary = Color(
        light: UIColor(red: 0.450, green: 0.420, blue: 0.380, alpha: 1),
        dark: UIColor(red: 0.640, green: 0.620, blue: 0.590, alpha: 1)
    )

    /// 따뜻한 조명 느낌의 포인트 컬러
    static let warmAccent = Color(
        light: UIColor(red: 0.760, green: 0.420, blue: 0.180, alpha: 1),
        dark: UIColor(red: 0.910, green: 0.580, blue: 0.300, alpha: 1)
    )

    /// 태그 칩 배경
    static let chipBackground = Color(
        light: UIColor(red: 0.945, green: 0.910, blue: 0.855, alpha: 1),
        dark: UIColor(red: 0.200, green: 0.185, blue: 0.170, alpha: 1)
    )
}

/// 표지가 없는 책을 위한 기본 커버 팔레트.
/// 책 id 해시로 색을 골라 항상 같은 책은 같은 색이 나온다.
enum CoverPalette {
    static let gradients: [[Color]] = [
        [Color(red: 0.75, green: 0.45, blue: 0.25), Color(red: 0.55, green: 0.28, blue: 0.15)],
        [Color(red: 0.30, green: 0.45, blue: 0.45), Color(red: 0.18, green: 0.30, blue: 0.32)],
        [Color(red: 0.50, green: 0.40, blue: 0.55), Color(red: 0.32, green: 0.24, blue: 0.40)],
        [Color(red: 0.65, green: 0.55, blue: 0.30), Color(red: 0.45, green: 0.36, blue: 0.18)],
        [Color(red: 0.40, green: 0.50, blue: 0.35), Color(red: 0.25, green: 0.34, blue: 0.22)],
        [Color(red: 0.60, green: 0.35, blue: 0.35), Color(red: 0.42, green: 0.20, blue: 0.22)]
    ]

    static func gradient(for seed: String) -> LinearGradient {
        var hash = 5381
        for byte in seed.utf8 { hash = (hash &* 33) &+ Int(byte) }
        let colors = gradients[abs(hash) % gradients.count]
        return LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}
