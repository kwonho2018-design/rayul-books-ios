import Foundation
import SwiftData
import Observation

/// GitHub Pages → SwiftData 동기화 오케스트레이터.
///
/// 흐름:
/// 1. 첫 실행이면 번들 샘플 콘텐츠를 심는다.
/// 2. 원격 manifest.json을 가져온다.
/// 3. schemaVersion이 앱이 지원하는 버전보다 높으면 중단 (기존 콘텐츠 유지).
/// 4. contentVersion이 로컬보다 높을 때만 변경된 책을 내려받는다.
/// 5. 파일 하나가 실패해도 전체를 멈추지 않고 건너뛴다 (기존 캐시 유지).
/// 6. 네트워크 실패 시 조용히 오프라인 모드로 전환한다.
@MainActor
@Observable
final class ContentSyncService {

    enum Phase: Equatable {
        case idle
        case syncing
        case upToDate
        case synced(updated: Int, failed: Int)
        case offline
        case failed(String)

        var label: String {
            switch self {
            case .idle: "대기 중"
            case .syncing: "동기화 중…"
            case .upToDate: "최신 상태"
            case .synced(let updated, let failed):
                failed == 0 ? "\(updated)권 업데이트됨" : "\(updated)권 업데이트, \(failed)건 실패(기존 콘텐츠 유지)"
            case .offline: "오프라인 콘텐츠 표시 중"
            case .failed(let message): message
            }
        }
    }

    private(set) var phase: Phase = .idle
    private(set) var lastSyncedAt: Date?

    var isShowingOfflineContent: Bool { phase == .offline }

    private let remote: RemoteContentRepositoryProtocol
    private let local: LocalContentRepository

    init(remote: RemoteContentRepositoryProtocol, local: LocalContentRepository) {
        self.remote = remote
        self.local = local
    }

    /// 앱 시작 시 1회: 번들 시드 후 동기화 시도
    func bootstrap(context: ModelContext) async {
        local.seedSampleContentIfNeeded(context: context)
        lastSyncedAt = local.syncMetadata(context: context).lastSyncedAt
        await sync(context: context, force: false)
    }

    /// 동기화 실행. force = true면 contentVersion과 무관하게 전체를 다시 받는다.
    func sync(context: ModelContext, force: Bool = false) async {
        guard phase != .syncing else { return }
        phase = .syncing

        let manifest: ManifestDTO
        do {
            manifest = try await remote.fetchManifest()
        } catch let error as SyncError where error == .rateLimited {
            phase = .failed(SyncError.rateLimited.userMessage)
            return
        } catch {
            // manifest 자체를 못 받으면 조용히 오프라인 모드
            phase = .offline
            return
        }

        guard manifest.schemaVersion <= AppConfig.supportedSchemaVersion else {
            phase = .failed(SyncError.schemaMismatch(
                remote: manifest.schemaVersion,
                supported: AppConfig.supportedSchemaVersion
            ).userMessage)
            return
        }

        let meta = local.syncMetadata(context: context)
        let needsSync = Self.shouldSync(
            localVersion: meta.contentVersion,
            remoteVersion: manifest.contentVersion,
            force: force || (manifest.forceRefresh ?? false),
            isFromBundle: meta.isFromBundle
        )
        guard needsSync else {
            meta.lastSyncedAt = .now
            lastSyncedAt = meta.lastSyncedAt
            try? context.save()
            phase = .upToDate
            return
        }

        var updated = 0
        var failed = 0

        for entry in manifest.books {
            // 변경되지 않은 책은 건너뛴다 (updatedAt 비교)
            if !force, !meta.isFromBundle,
               let existing = local.book(id: entry.id, context: context),
               existing.updatedAt >= entry.updatedAt {
                continue
            }
            do {
                let dto = try await remote.fetchBook(at: entry.jsonPath)
                try dto.validate()
                // Markdown은 best-effort: 없어도 책 자체는 저장한다.
                let markdownPath = dto.markdownPath ?? entry.markdownPath
                let markdown: String? = if let markdownPath, !markdownPath.isEmpty {
                    try? await remote.fetchText(at: markdownPath)
                } else { nil }
                local.upsert(dto: dto, markdown: markdown, context: context)
                updated += 1
            } catch {
                // 실패한 파일은 건너뛰고 기존 캐시 유지
                failed += 1
            }
        }

        local.pruneBooks(keeping: manifest.books.map(\.id), context: context)

        if let path = manifest.collectionsPath,
           let file = try? await remote.fetchCollections(at: path) {
            local.replaceCollections(file, context: context)
        }
        if let path = manifest.categoriesPath,
           let file = try? await remote.fetchCategories(at: path) {
            local.replaceCategories(file, context: context)
        }

        local.updateSyncMetadata(
            contentVersion: manifest.contentVersion,
            schemaVersion: manifest.schemaVersion,
            context: context
        )
        try? context.save()

        lastSyncedAt = .now
        phase = .synced(updated: updated, failed: failed)
    }

    /// 캐시 삭제 후 번들 콘텐츠로 복구하고 재동기화한다.
    func clearCacheAndResync(context: ModelContext) async {
        await ImageCacheService.shared.clear()
        local.resetContentToBundle(context: context)
        phase = .idle
        await sync(context: context, force: true)
    }

    /// 동기화 필요 여부 판단 (테스트 가능하도록 분리)
    nonisolated static func shouldSync(localVersion: Int, remoteVersion: Int, force: Bool, isFromBundle: Bool) -> Bool {
        if force { return true }
        if isFromBundle { return true }          // 아직 번들 샘플뿐이면 무조건 동기화
        return remoteVersion > localVersion      // 원격이 낮거나 같으면 건너뜀
    }
}
