import Foundation

/// npm `/-/v1/search` の `text` クエリ組み立て（[REGISTRY-API](https://github.com/npm/registry/blob/main/docs/REGISTRY-API.md)）。
public struct NpmRegistrySearchQuery: Sendable, Equatable {
    public enum KeywordsCombine: String, CaseIterable, Identifiable, Sendable {
        case keywordOr = "or"
        case keywordAnd = "and"

        public var id: String {
            rawValue
        }
    }

    public var freeText: String = ""
    public var author: String = ""
    public var maintainer: String = ""
    public var scope: String = ""
    public var keywords: String = ""
    public var keywordsCombine: KeywordsCombine = .keywordOr
    public var notUnstable: Bool = false
    public var isUnstable: Bool = false
    public var notInsecure: Bool = false
    public var isInsecure: Bool = false
    public var boostExactFalse: Bool = false

    public init() {}

    /// レジストリに送る `text` パラメータ。空なら `nil`。
    public func assembledSearchText() -> String? {
        var tokens: [String] = []

        if let value = trimmed(author) {
            tokens.append("author:\(value)")
        }
        if let value = trimmed(maintainer) {
            tokens.append("maintainer:\(value)")
        }
        if let scopeName = trimmedScope(scope) {
            tokens.append("scope:\(scopeName)")
        }
        if let keywordsValue = formattedKeywords() {
            tokens.append("keywords:\(keywordsValue)")
        }
        if notUnstable {
            tokens.append("not:unstable")
        }
        if isUnstable {
            tokens.append("is:unstable")
        }
        if notInsecure {
            tokens.append("not:insecure")
        }
        if isInsecure {
            tokens.append("is:insecure")
        }
        if boostExactFalse {
            tokens.append("boost-exact:false")
        }
        if let value = trimmed(freeText) {
            tokens.append(value)
        }

        let joined = tokens.joined(separator: " ")
        return joined.isEmpty ? nil : joined
    }

    private func trimmed(_ raw: String) -> String? {
        let value = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? nil : value
    }

    private func trimmedScope(_ raw: String) -> String? {
        guard var value = trimmed(raw) else { return nil }
        if value.hasPrefix("@") {
            value.removeFirst()
        }
        return value.isEmpty ? nil : value
    }

    private func formattedKeywords() -> String? {
        guard let raw = trimmed(keywords) else { return nil }
        let parts = raw.split { $0 == "," || $0 == "+" || $0 == " " }
            .map { String($0).trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        guard !parts.isEmpty else { return nil }
        switch keywordsCombine {
        case .keywordOr:
            return parts.joined(separator: ",")
        case .keywordAnd:
            return parts.joined(separator: "+")
        }
    }
}
