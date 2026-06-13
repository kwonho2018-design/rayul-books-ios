import Foundation
import UIKit

/// 표지 이미지 캐시: 메모리(NSCache) → 디스크(Caches/BookCovers) → 네트워크 순으로 조회한다.
/// 다운로드 실패 시 nil을 반환하고, 화면은 기본 커버 카드를 보여준다.
actor ImageCacheService {
    static let shared = ImageCacheService()

    private let memory = NSCache<NSString, UIImage>()
    private var directory: URL {
        FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            .appending(path: "BookCovers", directoryHint: .isDirectory)
    }

    init() {
        memory.countLimit = 100
    }

    /// 콘텐츠 저장소 상대 경로(예: "images/clean-code-cover.jpg")로 이미지를 가져온다.
    func image(for path: String?) async -> UIImage? {
        guard let path, !path.isEmpty else { return nil }
        let key = path as NSString

        if let cached = memory.object(forKey: key) {
            return cached
        }

        let fileURL = diskURL(for: path)
        if let data = try? Data(contentsOf: fileURL), let image = UIImage(data: data) {
            memory.setObject(image, forKey: key)
            return image
        }

        // 네트워크에서 다운로드 (실패해도 조용히 nil)
        let url = AppConfig.contentBaseURL.appending(path: path)
        guard let (data, response) = try? await URLSession.shared.data(from: url),
              (response as? HTTPURLResponse)?.statusCode == 200,
              let image = UIImage(data: data)
        else { return nil }

        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try? data.write(to: fileURL)
        memory.setObject(image, forKey: key)
        return image
    }

    func clear() {
        memory.removeAllObjects()
        try? FileManager.default.removeItem(at: directory)
    }

    /// 디스크 캐시 용량(바이트)
    func diskUsage() -> Int {
        guard let files = try? FileManager.default.contentsOfDirectory(
            at: directory, includingPropertiesForKeys: [.fileSizeKey]
        ) else { return 0 }
        return files.reduce(0) { total, url in
            total + ((try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0)
        }
    }

    private func diskURL(for path: String) -> URL {
        directory.appending(path: path.replacingOccurrences(of: "/", with: "_"))
    }
}
