import Foundation

enum ComposerCheckParser {
    static func parse(_ text: String) -> [OutdatedPackage] {
        if let packages = parseSchemaV1Check(text) {
            return packages
        }
        let sanitized = CLIOutputSanitizer.stripAnsi(text)
        if let jsonPackages = parseCcuObjectJSON(sanitized) {
            return jsonPackages
        }
        return parseGroupFormat(sanitized)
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

    static func composerHome(fromSchemaV1 text: String) -> String? {
        guard let root = CluiJson.rootObject(from: text),
              (root["command"] as? String) == "check"
        else {
            return nil
        }
        return root["composerHome"] as? String
    }

    private static func parseCcuObjectJSON(_ text: String) -> [OutdatedPackage]? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.hasPrefix("{"),
              CluiJson.rootObject(from: trimmed) == nil,
              let data = trimmed.data(using: .utf8),
              let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        else {
            return nil
        }

        return root.compactMap { name, value in
            guard let entry = value as? [String: Any] else { return nil }
            let installed = entry["installed"] as? String
            let target = (entry["inRange"] as? String) ?? (entry["latest"] as? String)
            guard target != nil || installed != nil else { return nil }
            return OutdatedPackage(name: name, current: installed, wanted: target)
        }
        .sorted { $0.name < $1.name }
    }

    private static func parseGroupFormat(_ text: String) -> [OutdatedPackage] {
        if text.localizedCaseInsensitiveContains("all dependencies match the latest available versions") {
            return []
        }

        var packages: [OutdatedPackage] = []
        for line in text.split(separator: "\n", omittingEmptySubsequences: false) {
            if let pkg = parseLine(String(line)) {
                packages.append(pkg)
            }
        }
        return packages
    }

    static func parseLine(_ line: String) -> OutdatedPackage? {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        let pattern = #/^(.+?)\s+(\S+)\s+→\s+(\S+)/#
        guard trimmed.contains("→"), let match = trimmed.firstMatch(of: pattern) else { return nil }

        var name = String(match.1).trimmingCharacters(in: .whitespaces)
        if name.hasSuffix(" (dev)") {
            name = String(name.dropLast(6)).trimmingCharacters(in: .whitespaces)
        }
        guard !name.isEmpty else { return nil }

        let current = String(match.2)
        let wanted = String(match.3)
        return OutdatedPackage(name: name, current: current, wanted: wanted)
    }
}
