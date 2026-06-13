# RAYUL BOOKS — 책을 읽읍시다 📚

개발자가 직접 고른 책, 핵심 문장, 짧은 해설을 소개하는 **iPhone 책 큐레이션 앱**.
콘텐츠는 GitHub 저장소에서 관리하며, **App Store 업데이트 없이** 앱에 새 책이 도착합니다.

## 저장소 구성

```
.
├── ChaekChaekChaek/   iOS 앱 (SwiftUI · SwiftData · iOS 17+)
├── book-content/      콘텐츠 저장소 → GitHub Pages로 배포
└── docs/              App Store 리뷰 노트 · 개인정보 처리방침 · 확장 계획
```

## 아키텍처

MVVM + Repository 패턴. 데이터 흐름은 단방향이다.

```
GitHub Pages (manifest.json, books/*.json, markdown/*.md, images/*)
        │ URLSession + async/await (읽기 전용, 토큰 없음)
        ▼
RemoteContentRepository ──▶ ContentSyncService ──▶ LocalContentRepository ──▶ SwiftData
                                                                                 │ @Query
                                                                                 ▼
                                                              ViewModel(필터/정렬/검색 로직) → SwiftUI View
```

- **콘텐츠**(Book, BookCollection, BookCategory)와 **사용자 데이터**(UserBookState, UserNote, ReadingSession)를 분리 — 동기화·캐시 삭제가 사용자 기록을 건드리지 않는다.
- 목록형 화면은 SwiftData `@Query`로 데이터를 받고, ViewModel은 필터·정렬·검색 등 순수 변환 로직을 담당한다 (SwiftData에 맞춘 MVVM 변형).
- Markdown은 네이티브 파서(`MarkdownContentLoader`)로 렌더링한다. WebView/JavaScript 없음.
- 표지 이미지는 메모리→디스크→네트워크 3단 캐시(`ImageCacheService`). 실패 시 기본 커버 카드.
- 검색은 초성 검색(`HangulMatcher`)과 결과 하이라이트를 지원한다.

## 동기화 규칙

1. 첫 실행: 번들 `SampleContent`를 SwiftData에 시드 → 즉시 사용 가능
2. 원격 `manifest.json`의 `contentVersion` > 로컬이면 변경된 책만 다운로드 (`updatedAt` 비교)
3. 파일 단위 검증 실패 → 그 파일만 건너뛰고 기존 캐시 유지
4. `schemaVersion`이 앱 지원 범위를 넘으면 동기화 중단, 기존 콘텐츠 유지 ("앱 업데이트 필요" 안내)
5. 네트워크 실패 → 조용히 오프라인 모드, 홈에 "오프라인 콘텐츠 표시 중" 표시
6. 설정 화면에서 수동 동기화 / 캐시 삭제(사용자 데이터 보존) 가능

## 빌드 방법

요구사항: Xcode 15+ (iOS 17 SDK)

### 방법 A — XcodeGen (권장)

```bash
brew install xcodegen
cd ChaekChaekChaek
xcodegen generate
open ChaekChaekChaek.xcodeproj
```

### 방법 B — 수동으로 프로젝트 만들기

1. Xcode → New Project → iOS App, 이름 `ChaekChaekChaek`, Interface: SwiftUI, 최소 버전 iOS 17.0
2. `ChaekChaekChaek/ChaekChaekChaek/` 아래 폴더(App, Models, Repositories, Services, ViewModels, Views)를 드래그해 타깃에 추가
3. `Resources/SampleContent` 폴더는 **"Create folder references"(파란 폴더)** 로 추가 — 하위 경로 유지 필요
4. 테스트 타깃에 `Tests/ChaekChaekChaekTests.swift` 추가

### 필수 설정 1가지

`App/AppConfig.swift`의 `contentBaseURL`을 본인의 GitHub Pages 주소로 변경:

```swift
static let contentBaseURL = URL(string: "https://<github-id>.github.io/book-content")!
```

## 콘텐츠 배포 (최초 1회)

```bash
cd book-content
git init && git add . && git commit -m "초기 콘텐츠"
gh repo create book-content --public --source . --push
# GitHub → Settings → Pages → Source: "GitHub Actions" 선택
```

이후에는 책을 추가하고 push만 하면 됩니다. 자세한 규칙은 `book-content/README.md` 참고.

## 테스트

Xcode에서 ⌘U. 커버 범위: manifest/book 파싱, contentVersion 비교, 오프라인 모드,
잘못된 JSON 건너뛰기, schemaVersion 불일치, 검색(초성 포함), 필터/정렬,
저장함 상태 전이, 독서 기록 저장, 캐시 삭제 시 사용자 데이터 보존.

## 보안 · 심사 대응 요약

- 원격에서 받는 것은 JSON / Markdown / 이미지뿐. 실행 코드·JS·동적 프레임워크 없음 (가이드라인 2.5.2 준수)
- 앱에 토큰·비밀키 없음. 콘텐츠 수정 권한은 GitHub 저장소 권한으로만 통제
- 사용자 업로드 불가, 관리자 화면 없음 → UGC 모더레이션 의무 없음
- 검색·저장함·독서 기록·오프라인 캐시·컬렉션을 갖춘 네이티브 앱 (4.2 최소 기능성 대응)
- 개인 데이터 수집 없음 — `docs/PrivacyPolicy.md` 참고

자세한 문서: `docs/AppStoreReviewNotes.md`, `docs/PrivacyPolicy.md`, `docs/Roadmap.md`
