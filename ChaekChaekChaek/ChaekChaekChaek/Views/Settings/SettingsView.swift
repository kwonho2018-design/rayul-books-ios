import SwiftUI
import SwiftData

struct SettingsView: View {
    @Environment(ContentSyncService.self) private var syncService
    @Environment(\.modelContext) private var modelContext
    @Query private var metadata: [SyncMetadata]

    @State private var showClearCacheConfirm = false
    @State private var isWorking = false

    private var meta: SyncMetadata? { metadata.first }

    var body: some View {
        NavigationStack {
            Form {
                Section("동기화") {
                    Button {
                        Task {
                            isWorking = true
                            await syncService.sync(context: modelContext, force: true)
                            isWorking = false
                        }
                    } label: {
                        HStack {
                            Label("지금 동기화", systemImage: "arrow.triangle.2.circlepath")
                            Spacer()
                            if isWorking || syncService.phase == .syncing {
                                ProgressView()
                            }
                        }
                    }
                    .disabled(syncService.phase == .syncing)

                    LabeledContent("상태", value: syncService.phase.label)

                    if let lastSynced = syncService.lastSyncedAt ?? meta?.lastSyncedAt {
                        LabeledContent("마지막 동기화", value: lastSynced.formatted(date: .abbreviated, time: .shortened))
                    }
                }

                Section("저장 공간") {
                    Button(role: .destructive) {
                        showClearCacheConfirm = true
                    } label: {
                        Label("캐시 삭제", systemImage: "trash")
                    }
                    .confirmationDialog(
                        "콘텐츠 캐시를 삭제할까요?",
                        isPresented: $showClearCacheConfirm,
                        titleVisibility: .visible
                    ) {
                        Button("삭제 후 재동기화", role: .destructive) {
                            Task {
                                isWorking = true
                                await syncService.clearCacheAndResync(context: modelContext)
                                isWorking = false
                            }
                        }
                    } message: {
                        Text("내 저장함과 독서 기록은 지워지지 않습니다.")
                    }
                }

                Section("정보") {
                    LabeledContent("앱 버전", value: "\(AppConfig.appVersion) (\(AppConfig.buildNumber))")
                    LabeledContent("콘텐츠 버전", value: meta.map { "\($0.contentVersion)" } ?? "-")
                    LabeledContent("스키마 버전", value: meta.map { "\($0.schemaVersion)" } ?? "-")
                }

                Section("개인정보") {
                    NavigationLink("개인정보 안내") {
                        PrivacyInfoView()
                    }
                    if let mailURL = URL(string: "mailto:\(AppConfig.feedbackEmail)") {
                        Link(destination: mailURL) {
                            Label("피드백 보내기", systemImage: "envelope")
                        }
                    }
                }

                Section {
                    Text("다크 모드와 글자 크기는 시스템 설정을 따릅니다.")
                        .font(.footnote)
                        .foregroundStyle(Color.inkSecondary)
                }
            }
            .navigationTitle("설정")
        }
    }
}

/// 개인정보 안내: 이 앱은 어떤 개인 데이터도 수집·전송하지 않는다.
struct PrivacyInfoView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("개인정보 안내")
                    .font(.title2.bold())
                    .foregroundStyle(Color.ink)

                Group {
                    bullet("이 앱은 회원가입과 로그인이 없습니다.")
                    bullet("저장함, 독서 기록, 메모, 별점은 모두 이 기기에만 저장되며 외부로 전송되지 않습니다.")
                    bullet("앱은 책 콘텐츠(JSON, Markdown, 이미지)를 공개 GitHub Pages에서 내려받기만 합니다.")
                    bullet("분석 도구, 광고 SDK, 추적 기술을 사용하지 않습니다.")
                    bullet("앱을 삭제하면 모든 사용자 데이터가 함께 삭제됩니다.")
                }
            }
            .padding(20)
        }
        .background(Color.paperBackground)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func bullet(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Text("•").foregroundStyle(Color.warmAccent)
            Text(text)
                .font(.body)
                .foregroundStyle(Color.ink)
                .lineSpacing(4)
        }
    }
}
