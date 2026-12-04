import Foundation

/// Packagist 公開 API（匿名 read-only）。
public enum PackagistClient {
    public enum ClientError: Error, LocalizedError {
        case badStatus(Int)
        case decodeFailed

        public var errorDescription: String? {
            switch self {
            case let .badStatus(code): "Packagist HTTP \(code)"
            case .decodeFailed: "Packagist JSON のデコードに失敗しました"
            }
        }
    }

    private struct SearchResponse: Decodable {
        struct Result: Decodable {
            let name: String
            let description: String?
        }

        let results: [Result]
    }

    private struct ListResponse: Decodable {
        let packageNames: [String]
    }

    /// キーワード検索（`search.json`）。
    public static func search(text: String, size: Int = 30) async throws -> [NpmCatalogPackage] {
        var components = URLComponents(string: "https://packagist.org/search.json")!
        components.queryItems = [
            URLQueryItem(name: "q", value: text),
            URLQueryItem(name: "per_page", value: String(min(max(size, 1), 50))),
        ]
        guard let url = components.url else { return [] }
        let (data, response) = try await URLSession.shared.data(from: url)
        guard let http = response as? HTTPURLResponse, (200 ... 299).contains(http.statusCode) else {
            throw ClientError.badStatus((response as? HTTPURLResponse)?.statusCode ?? -1)
        }
        let decoded = try JSONDecoder().decode(SearchResponse.self, from: data)
        return decoded.results.map {
            NpmCatalogPackage(name: $0.name, version: nil, description: $0.description)
        }
    }

    /// 全パッケージ名一覧（名前のみ、約 48 万件 — 一回ダウンロードしてローカルでバケット分け）。
    public static func fetchAllPackageNames() async throws -> [NpmCatalogPackage] {
        guard let url = URL(string: "https://packagist.org/packages/list.json") else { return [] }
        let (data, response) = try await URLSession.shared.data(from: url)
        guard let http = response as? HTTPURLResponse, (200 ... 299).contains(http.statusCode) else {
            throw ClientError.badStatus((response as? HTTPURLResponse)?.statusCode ?? -1)
        }
        let decoded = try JSONDecoder().decode(ListResponse.self, from: data)
        return decoded.packageNames.map { NpmCatalogPackage(name: $0, version: nil, description: nil) }
    }
}
