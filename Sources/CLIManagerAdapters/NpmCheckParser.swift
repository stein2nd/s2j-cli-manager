import Foundation

enum NpmCheckParser {
    /// `global-npm check --format json` (schema v1) を優先し、失敗時は ncu テキスト行をパースする。
    static func parse(_ text: String) -> [OutdatedPackage] {
        if let packages = parseSchemaV1Check(text) {
            return packages
        }
        return parseNcuText(text)
    }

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

    private static func parseNcuText(_ text: String) -> [OutdatedPackage] {
        text
            .split(separator: "\n", omittingEmptySubsequences: false)
            .compactMap { parseLine(String($0)) }
    }

    static func parseLine(_ line: String) -> OutdatedPackage? {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        let pattern = #/^(\S+)\s+(\S+)\s+→\s+(\S+)/#
        guard trimmed.contains("→"), let match = trimmed.firstMatch(of: pattern) else { return nil }
        return OutdatedPackage(name: String(match.1), current: String(match.2), wanted: String(match.3))
    }
}
