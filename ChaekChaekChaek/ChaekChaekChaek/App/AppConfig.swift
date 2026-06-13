import Foundation

/// 앱 전역 설정.
/// 콘텐츠 저장소 주소만 본인의 GitHub Pages 주소로 바꾸면 된다.
/// 예: https://<github-id>.github.io/book-content
enum AppConfig {
    /// 콘텐츠를 읽어올 public GitHub Pages 루트 URL.
    /// 토큰/비밀키는 절대 넣지 않는다. 읽기 전용 public endpoint만 사용한다.
    static let contentBaseURL = URL(string: "https://kwonho2018-design.github.io/book-content")!

    /// 네트워크 요청 타임아웃(초)
    static let requestTimeout: TimeInterval = 15

    /// 이 앱 빌드가 이해할 수 있는 콘텐츠 스키마 버전.
    /// 원격 manifest의 schemaVersion이 이 값보다 크면 동기화를 중단하고 기존 콘텐츠를 유지한다.
    static let supportedSchemaVersion = 1

    static var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
    }

    static var buildNumber: String {
        Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
    }

    static let feedbackEmail = "kwonho2018@gmail.com"
}
