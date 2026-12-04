import Foundation

/// global-npm check の出力を古いバージョン情報の一覧に変換する。
enum NpmCheckParser {
    /// schema v1 JSON を優先し、失敗時は ncu テキスト行をパースする。
    static func parse(_ text: String) -> [OutdatedPackage] {
        if let packages = parseSchemaV1Check(text) {
            return packages
        }
        return parseNcuText(text)
    }

    /// schema v1 の check コマンド JSON からアップデート候補を取り出す。
    static func parseSchemaV1Check(_ text: String) -> [OutdatedPackage]? {
        guard let root = CluiJson.rootObject(from: text),
              (root["command"] as? String) == "check",
              let packages = root["packages"] as? [[String: Any]]
        else {
            return nil
        }
        return packages.compactMap { entry in
            guard let name = entry["name"] as? String, !name.isEmpty else { return nil }
            let current = entry["current"] as? String
            let wanted = entry["wanted"] as? String
            return OutdatedPackage(name: name, current: current, wanted: wanted)
        }
        .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    /// ncu 形式のテキスト出力を行ごとにパースする。
    private static func parseNcuText(_ text: String) -> [OutdatedPackage] {
        text
            .split(separator: "\n", omittingEmptySubsequences: false)
            .compactMap { parseLine(String($0)) }
    }

    /// `名前 現在 → 希望` 形式の 1 行をアップデート候補に変換する。
    static func parseLine(_ line: String) -> OutdatedPackage? {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        let pattern = #/^(\S+)\s+(\S+)\s+→\s+(\S+)/#
        guard trimmed.contains("→"), let match = trimmed.firstMatch(of: pattern) else { return nil }
        return OutdatedPackage(name: String(match.1), current: String(match.2), wanted: String(match.3))
    }
}
