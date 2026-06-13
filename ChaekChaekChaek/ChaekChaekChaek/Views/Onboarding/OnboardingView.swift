import SwiftUI

/// 3장 이내의 온보딩. 첫 실행에서 불필요한 시스템 권한을 요청하지 않는다.
struct OnboardingView: View {
    let onFinish: () -> Void

    @State private var page = 0

    var body: some View {
        VStack {
            TabView(selection: $page) {
                OnboardingPage(
                    systemImage: "books.vertical.fill",
                    title: "RAYUL BOOKS",
                    subtitle: "책을 읽읍시다",
                    message: "개발자가 직접 고른 책을 읽고,\n저장하고, 기록하세요."
                )
                .tag(0)

                OnboardingPage(
                    systemImage: "quote.opening",
                    title: "핵심만, 깊이 있게",
                    subtitle: "큐레이션",
                    message: "핵심 문장, 짧은 해설, 읽을 이유까지.\n새 책은 자동으로 도착합니다."
                )
                .tag(1)

                OnboardingPage(
                    systemImage: "bookmark.fill",
                    title: "나만의 서재",
                    subtitle: "기록",
                    message: "저장함과 독서 기록은\n내 기기에만 안전하게 저장됩니다."
                )
                .tag(2)
            }
            .tabViewStyle(.page)
            .indexViewStyle(.page(backgroundDisplayMode: .always))

            Button {
                if page < 2 {
                    withAnimation { page += 1 }
                } else {
                    onFinish()
                }
            } label: {
                Text(page < 2 ? "다음" : "시작하기")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            .padding(.horizontal, 32)
            .padding(.bottom, 24)

            if page < 2 {
                Button("건너뛰기", action: onFinish)
                    .font(.subheadline)
                    .foregroundStyle(Color.inkSecondary)
                    .padding(.bottom, 8)
            }
        }
        .background(Color.paperBackground.ignoresSafeArea())
    }

}

private struct OnboardingPage: View {
    let systemImage: String
    let title: String
    let subtitle: String
    let message: String

    var body: some View {
        VStack(spacing: 20) {
            Spacer()
            Image(systemName: systemImage)
                .font(.system(size: 64))
                .foregroundStyle(Color.warmAccent)

            Text(subtitle)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.warmAccent)

            Text(title)
                .font(.largeTitle.bold())
                .foregroundStyle(Color.ink)

            Text(message)
                .font(.body)
                .foregroundStyle(Color.inkSecondary)
                .multilineTextAlignment(.center)
                .lineSpacing(6)
            Spacer()
        }
        .padding(.horizontal, 32)
    }
}
