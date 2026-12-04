import CLIManagerCore
import Foundation

/// global-npm list の JSON またはツリー形式テキストをグローバルパッケージ行に変換する。
enum NpmListParser {
    /// schema v1 JSON を優先し、失敗時はテキストツリーをパースする。
    static func parse(_ text: String) -> [GlobalPackageRow] {
        if let rows = parseSchemaV1List(text) {
            return rows
        }
        return parseTreeText(text)
    }

    /// schema v1 の list コマンド JSON からパッケージ一覧を取り出す。
    static func parseSchemaV1List(_ text: String) -> [GlobalPackageRow]? {
        guard let root = CluiJson.rootObject(from: text),
              (root["command"] as? String) == "list",
              let packages = root["packages"] as? [[String: Any]]
        else {
            return nil
        }
        return packages.compactMap { entry in
            guard let name = entry["name"] as? String,
                  let version = entry["version"] as? String,
                  !name.isEmpty,
                  !version.isEmpty
            else { return nil }
            return GlobalPackageRow(name: name, version: version, ecosystem: .npm)
        }
    }

    /// npm list のインデント付きツリー行を順にパースする。
    private static func parseTreeText(_ text: String) -> [GlobalPackageRow] {
        var rows: [GlobalPackageRow] = []
        for line in text.split(separator: "\n", omittingEmptySubsequences: false) {
            let raw = String(line)
            guard let (name, version) = parseTreeLine(raw) else { continue }
            rows.append(GlobalPackageRow(name: name, version: version, ecosystem: .npm))
        }
        return rows
    }

    /// ツリー行からパッケージ名とバージョンの組を抽出する。
    static func parseTreeLine(_ line: String) -> (String, String)? {
        var trimmed = line.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return nil }

        while let range = trimmed.range(of: #"^[│├└─\s]+"#, options: .regularExpression) {
            trimmed = String(trimmed[range.upperBound...])
        }

        if trimmed.hasPrefix("/") || trimmed.hasPrefix("~") {
            return nil
        }

        if !trimmed.contains("@") {
            let parts = trimmed.split(separator: " ", maxSplits: 1).map(String.init)
            guard let name = parts.first, !name.isEmpty else { return nil }
            let version = parts.count > 1 ? parts[1] : nil
            return version.map { (name, $0) }
        }

        guard let lastAt = trimmed.lastIndex(of: "@") else { return nil }
        let name = String(trimmed[..<lastAt])
        let version = String(trimmed[trimmed.index(after: lastAt)...])
        guard !name.isEmpty, !version.isEmpty else { return nil }
        return (name, version)
    }
}
