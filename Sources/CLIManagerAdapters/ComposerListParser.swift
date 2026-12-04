import CLIManagerCore
import Foundation

/// global-composer list の JSON またはテキスト出力をグローバルパッケージ行に変換する。
enum ComposerListParser {
    /// schema v1 JSON またはプレーンテキストから Composer グローバル一覧を得る。
    static func parse(_ text: String, home: String) -> [GlobalPackageRow] {
        if let parsed = parseSchemaV1List(text) {
            let homePath = parsed.composerHome ?? home
            return parsed.rows.map {
                GlobalPackageRow(name: $0.name, version: $0.version, ecosystem: .composer, homePath: homePath)
            }
        }
        return parseText(text, home: home)
    }

    /// schema v1 の list JSON から COMPOSER_HOME とパッケージ行を取り出す。
    static func parseSchemaV1List(_ text: String) -> (composerHome: String?, rows: [(name: String, version: String)])? {
        guard let root = CluiJson.rootObject(from: text),
              (root["command"] as? String) == "list",
              let packages = root["packages"] as? [[String: Any]]
        else {
            return nil
        }
        let rows = packages.compactMap { entry -> (String, String)? in
            guard let name = entry["name"] as? String,
                  let version = entry["version"] as? String,
                  !name.isEmpty,
                  !version.isEmpty
            else { return nil }
            return (name, version)
        }
        return (root["composerHome"] as? String, rows)
    }

    /// `COMPOSER_HOME=` 行とパッケージ行を含むテキストをパースする。
    private static func parseText(_ text: String, home: String) -> [GlobalPackageRow] {
        var composerHome = home
        var rows: [GlobalPackageRow] = []

        for line in text.split(separator: "\n", omittingEmptySubsequences: false) {
            let trimmed = String(line).trimmingCharacters(in: .whitespaces)
            if trimmed.isEmpty {
                continue
            }
            if trimmed.hasPrefix("COMPOSER_HOME=") {
                let value = trimmed.dropFirst("COMPOSER_HOME=".count)
                if !value.isEmpty {
                    composerHome = String(value)
                }
                continue
            }
            if trimmed.hasPrefix("Changed current directory") {
                continue
            }
            guard let (name, version) = parsePackageLine(trimmed) else { continue }
            rows.append(
                GlobalPackageRow(name: name, version: version, ecosystem: .composer, homePath: composerHome)
            )
        }
        return rows
    }

    /// `パッケージ名 バージョン` 形式の 1 行から名前と版を抽出する。
    static func parsePackageLine(_ line: String) -> (String, String)? {
        guard let match = line.firstMatch(of: #/^([A-Za-z0-9][A-Za-z0-9.\-_/]*)\s+(\d+\.\d+[^\s]*)/#) else {
            return nil
        }
        return (String(match.1), String(match.2))
    }
}
