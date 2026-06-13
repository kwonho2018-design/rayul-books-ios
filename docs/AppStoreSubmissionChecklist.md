# RAYUL BOOKS App Store 제출 체크리스트

최종 점검일: 2026-06-13

## 통과

- 앱 이름: RAYUL BOOKS
- 앱 아이콘: `Assets.xcassets/AppIcon.appiconset/AppIcon1024.png`
- 대상 기기: iPhone 전용 (`TARGETED_DEVICE_FAMILY = 1`)
- 번들 ID: `com.chaekchaekchaek.ChaekChaekChaek`
- 버전: `1.0.0 (1)`
- 암호화: `ITSAppUsesNonExemptEncryption = false`
- 권한 요청: 없음
- Privacy Manifest: 포함됨 (`PrivacyInfo.xcprivacy`)
- 광고/분석/트래킹 SDK: 없음
- 결제/IAP/구독: 없음
- WebView/JavaScript 실행: 없음
- 원격 콘텐츠: public GitHub Pages의 JSON/Markdown 정적 파일만 읽음
- 개인정보 처리방침 URL: https://kwonho2018-design.github.io/book-content/privacy-policy.html
- 지원 URL: https://kwonho2018-design.github.io/book-content/support.html
- 콘텐츠 저장소 배포: GitHub Pages 확인, `contentVersion = 4`
- 테스트: 27개 통과
- 실제 iPhone 설치/실행: 성공
- iOS Release archive: 성공 (`/tmp/RAYULBOOKS.xcarchive`)

## 제출 전 남은 항목

- App Store Connect에 새 앱 레코드 생성 또는 기존 레코드 확인
- App Store Distribution 인증서/프로비저닝 생성 또는 Xcode Organizer의 자동 서명으로 Export/Upload
- 업로드용 최종 IPA에서 `get-task-allow = false` 확인
- 제품 페이지 메타데이터 입력: 설명, 키워드, 저작권, 카테고리 Books
- iPhone 스크린샷 1-10장 업로드
- App Privacy는 "Data Not Collected"로 입력
- 앱 심사 메모에 `docs/AppStoreReviewNotes.md` 내용을 요약해서 입력
- 책 소개/문장 콘텐츠는 직접 작성 또는 사용 허가가 있는 내용만 유지
