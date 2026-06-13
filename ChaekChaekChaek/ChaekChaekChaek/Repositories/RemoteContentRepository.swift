import Foundation

enum SyncError: Error, Equatable {
    case invalidURL
    case network
    case timeout
    case notFound(String)
    case rateLimited
    case server(Int)
    case decoding(String)
    case schemaMismatch(remote: Int, supported: Int)

    var userMessage: String {
        switch self {
        case .invalidURL: "콘텐츠 주소가 올바르지 않습니다."
        case .network: "네트워크에 연결할 수 없습니다."
        case .timeout: "요청 시간이 초과되었습니다."
        case .notFound(let path): "파일을 찾을 수 없습니다: \(path)"
        case .rateLimited: "요청이 너무 많습니다. 잠시 후 다시 시도해 주세요."
        case .server(let code): "서버 오류 (\(code))"
        case .decoding(let detail): "콘텐츠 형식 오류: \(detail)"
        case .schemaMismatch: "새 콘텐츠를 보려면 앱을 업데이트해 주세요."
        }
    }
}

protocol RemoteContentRepositoryProtocol: Sendable {
    func fetchManifest() async throws -> ManifestDTO
    func fetchBook(at path: String) async throws -> BookDTO
    func fetchText(at path: String) async throws -> String
    func fetchCollections(at path: String) async throws -> CollectionsFileDTO
    func fetchCategories(at path: String) async throws -> CategoriesFileDTO
}

/// public GitHub Pages(raw JSON/Markdown/이미지)만 읽는 저장소.
/// 실행 코드는 절대 다운로드하지 않으며, 쓰기 토큰도 존재하지 않는다.
final class RemoteContentRepository: RemoteContentRepositoryProtocol {
    private let baseURL: URL
    private let session: URLSession

    init(baseURL: URL = AppConfig.contentBaseURL) {
        self.baseURL = baseURL
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = AppConfig.requestTimeout
        // manifest는 항상 신선해야 하므로 HTTP 캐시를 신뢰하지 않는다.
        config.requestCachePolicy = .reloadIgnoringLocalCacheData
        self.session = URLSession(configuration: config)
    }

    func fetchManifest() async throws -> ManifestDTO {
        try await decode(ManifestDTO.self, at: "manifest.json")
    }

    func fetchBook(at path: String) async throws -> BookDTO {
        try await decode(BookDTO.self, at: path)
    }

    func fetchCollections(at path: String) async throws -> CollectionsFileDTO {
        try await decode(CollectionsFileDTO.self, at: path)
    }

    func fetchCategories(at path: String) async throws -> CategoriesFileDTO {
        try await decode(CategoriesFileDTO.self, at: path)
    }

    func fetchText(at path: String) async throws -> String {
        let data = try await rawData(at: path)
        guard let text = String(data: data, encoding: .utf8) else {
            throw SyncError.decoding("UTF-8 텍스트가 아닙니다: \(path)")
        }
        return text
    }

    // MARK: - 내부 구현

    private func decode<T: Decodable>(_ type: T.Type, at path: String) async throws -> T {
        let data = try await rawData(at: path)
        do {
            return try JSONDecoder.content.decode(type, from: data)
        } catch {
            throw SyncError.decoding("\(path): \(error.localizedDescription)")
        }
    }

    private func rawData(at path: String) async throws -> Data {
        guard !path.isEmpty else { throw SyncError.invalidURL }
        let url = baseURL.appending(path: path)

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(from: url)
        } catch let urlError as URLError {
            throw urlError.code == .timedOut ? SyncError.timeout : SyncError.network
        } catch {
            throw SyncError.network
        }

        guard let http = response as? HTTPURLResponse else { throw SyncError.network }
        switch http.statusCode {
        case 200: return data
        case 403, 429: throw SyncError.rateLimited   // GitHub rate limit
        case 404: throw SyncError.notFound(path)
        default: throw SyncError.server(http.statusCode)
        }
    }
}
