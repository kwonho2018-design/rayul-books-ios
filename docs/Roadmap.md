# RAYUL BOOKS — 향후 확장 계획

## MVP (v1.0) — 현재 범위

- GitHub Pages 기반 콘텐츠 동기화 (로그인/서버/Firebase/결제 없음)
- 홈 · 책장 · 검색(초성) · 저장함 · 독서 기록 · 컬렉션 · 설정
- 오프라인 캐시 + 번들 샘플 콘텐츠

## v1.1 — 사용 경험 다듬기

| 항목 | 메모 |
|---|---|
| 위젯: 오늘의 책 | WidgetKit. 동일한 `todaysBook` 결정 로직 공유 |
| App Intents / Siri 검색 | "RAYUL BOOKS에서 클린 코드 찾아줘". Spotlight 인덱싱 포함 |
| 독서 목표 | 연간 권수 목표 + 진행률 (Apple Books 벤치마킹) |

## v1.2 — 데이터 이동성

| 항목 | 메모 |
|---|---|
| CloudKit 동기화 | 독서 기록·저장함을 iCloud로. SwiftData + CloudKit 미러링. 모델에 기본값/옵셔널 제약 검토 필요 |
| 독서 기록 내보내기 | CSV/Markdown 내보내기 (ShareLink) |
| Share Extension | 다른 앱에서 문장을 책 메모로 저장 |

## v1.3 — 알림과 입력

| 항목 | 메모 |
|---|---|
| 새 책 알림 | APNs. 서버리스로 가려면 GitHub Actions → APNs 직접 호출 또는 FCM. manifest의 `contentVersion` 변경 시 발송 |
| ISBN 바코드 스캔 | VisionKit `DataScannerViewController`. 스캔한 ISBN이 큐레이션에 있으면 상세로 이동 |

## v2.0 — 플랫폼 확장

| 항목 | 메모 |
|---|---|
| iPadOS 최적화 | NavigationSplitView 3-column |
| macOS (Catalyst 또는 네이티브) | 콘텐츠 모델/서비스 레이어는 그대로 재사용 가능 |
| watchOS 독서 타이머 | WatchConnectivity로 세션 기록 전달 |

## 콘텐츠 파이프라인 개선 (앱 배포와 무관하게 진행 가능)

- `sha256` 필드 활용한 파일 무결성 검증
- 콘텐츠 작성 CLI/템플릿 생성기 (book JSON + markdown 스캐폴딩)
- GitHub Actions에 이미지 최적화(리사이즈/webp 변환) 단계 추가
- 다국어 콘텐츠 (`manifest`에 locale 필드 추가 → schemaVersion 2)

## 기술 부채 관리 원칙

- `schemaVersion`을 올리는 변경은 항상 하위 호환 기간을 두고, 구버전 앱이 기존 콘텐츠로 동작하는지 확인 후 배포
- 사용자 데이터 모델(UserNote 등) 마이그레이션은 SwiftData VersionedSchema 도입 후 진행
