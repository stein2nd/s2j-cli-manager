import Foundation

/// npm 公開レジストリの検索 API（匿名 read-only）。
///
/// - Note: `/-/all` 一括一覧は廃止 (404)。`/-/v1/search` が正本に近い。
public struct NpmCatalogPackage: Sendable, Identifiable, Equatable {
    public var id: String {
        name
    }

    public let name: String
    public let version: String?
    public let description: String?

    public init(name: String, version: String?, description: String?) {
        self.name = name
        self.version = version
        self.description = description
    }
}

private struct NpmRegistrySearchPackage: Decodable {
    let name: String
    let version: String?
    let description: String?
}

private struct NpmRegistrySearchObject: Decodable {
    let package: NpmRegistrySearchPackage
}

private struct NpmRegistrySearchResponse: Decodable {
    let objects: [NpmRegistrySearchObject]
    let total: Int?
}

public enum NpmRegistryClient {
    public enum ClientError: Error, LocalizedError {
        case badStatus(Int)
        case decodeFailed
        case queryTooShort

        public var errorDescription: String? {
            switch self {
            case let .badStatus(code): "npm registry HTTP \(code)"
            case .decodeFailed: "npm registry JSON のデコードに失敗しました"
            case .queryTooShort: "npm 検索は 2 文字以上のキーワードが必要です"
            }
        }
    }

    /// キーワード検索（`/-/v1/search`）。1 文字クエリはレジストリが 400 を返す。
    public static func search(text: String, size: Int = 100) async throws -> [NpmCatalogPackage] {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 2 else {
            throw ClientError.queryTooShort
        }
        let cappedSize = min(max(size, 1), 100)
        var components = URLComponents(string: "https://registry.npmjs.org/-/v1/search")!
        components.queryItems = [
            URLQueryItem(name: "text", value: trimmed),
            URLQueryItem(name: "size", value: String(cappedSize)),
        ]
        guard let url = components.url else { return [] }
        let (data, response) = try await URLSession.shared.data(from: url)
        guard let http = response as? HTTPURLResponse, (200 ... 299).contains(http.statusCode) else {
            throw ClientError.badStatus((response as? HTTPURLResponse)?.statusCode ?? -1)
        }
        let decoded = try JSONDecoder().decode(NpmRegistrySearchResponse.self, from: data)
        return decoded.objects.map {
            NpmCatalogPackage(
                name: $0.package.name,
                version: $0.package.version,
                description: $0.package.description
            )
        }
    }
}
