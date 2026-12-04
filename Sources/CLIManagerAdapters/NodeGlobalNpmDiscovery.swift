import CLIManagerCore
import Foundation

/// nvm / fnm 等の Node バージョン管理環境から global-npm と node の所在を探す。
enum NodeGlobalNpmDiscovery {
    /// PATH 解決と各バージョン管理ツールのスキャン結果を重複なく結合する。
    static func distinctExecutablePaths() -> [String] {
        var paths: [String] = []
        if let resolved = ProcessRunner.resolveExecutable("global-npm") {
            paths.append(resolved)
        }
        for path in allVersionManagerPaths() where !paths.contains(path) {
            paths.append(path)
        }
        return paths
    }

    /// global-npm のパスからバージョン管理ツール名と Node 版の表示ラベルを作る。
    static func nodeRuntimeLabel(from executablePath: String) -> String? {
        if let label = labelAfterMarker(executablePath, marker: "/.nvm/versions/node/", manager: "nvm") {
            return label
        }
        if let label = labelBetween(
            executablePath,
            start: "/fnm/node-versions/",
            end: "/installation/",
            manager: "fnm"
        ) {
            return label
        }
        if let label = labelAfterMarker(executablePath, marker: "/mise/installs/node/", manager: "mise") {
            return label
        }
        if let label = labelAfterMarker(executablePath, marker: "/.volta/tools/image/node/", manager: "Volta") {
            return label
        }
        if let label = labelAfterMarker(executablePath, marker: "/.asdf/installs/nodejs/", manager: "asdf") {
            return label
        }
        if let label = labelAfterMarker(executablePath, marker: "/n/versions/node/", manager: "n") {
            return label
        }
        return nil
    }

    /// 各 Node バージョン管理ツール配下の global-npm パスをまとめて収集する。
    private static func allVersionManagerPaths() -> [String] {
        nvmPaths()
            + fnmPaths()
            + misePaths()
            + voltaPaths()
            + asdfPaths()
            + nPaths()
    }

    // MARK: - nvm

    /// nvm の Node 版ディレクトリを走査して global-npm のパスを得る。
    private static func nvmPaths() -> [String] {
        let versionsRoot = nvmVersionsNodeDirectory()
        return scanFlatBinLayout(
            versionsRoot: versionsRoot,
            preferredVersion: nvmDefaultNodeVersion()
        )
    }

    /// NVM_DIR または `~/.nvm` 配下の versions/node ルート URL を返す。
    private static func nvmVersionsNodeDirectory() -> URL {
        let home = FileManager.default.homeDirectoryForCurrentUser
        let nvmRoot: URL = if let env = ProcessInfo.processInfo.environment["NVM_DIR"], !env.isEmpty {
            URL(fileURLWithPath: env, isDirectory: true)
        } else {
            home.appendingPathComponent(".nvm", isDirectory: true)
        }
        return nvmRoot.appendingPathComponent("versions/node", isDirectory: true)
    }

    /// nvm の default エイリアスファイルから既定 Node 版を読む。
    private static func nvmDefaultNodeVersion() -> String? {
        let aliasFile = nvmVersionsNodeDirectory()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("alias/default", isDirectory: false)
        return trimmedFileContents(aliasFile)
    }

    // MARK: - fnm

    /// fnm の node-versions をネストレイアウトで走査する。
    private static func fnmPaths() -> [String] {
        let versionsRoot = fnmRootDirectory().appendingPathComponent("node-versions", isDirectory: true)
        return scanNestedBinLayout(
            versionsRoot: versionsRoot,
            installationComponent: "installation",
            preferredVersion: fnmDefaultNodeVersion()
        )
    }

    /// FNM_DIR またはデフォルトの fnm データディレクトリを返す。
    private static func fnmRootDirectory() -> URL {
        if let env = ProcessInfo.processInfo.environment["FNM_DIR"], !env.isEmpty {
            return URL(fileURLWithPath: env, isDirectory: true)
        }
        return FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".local/share/fnm", isDirectory: true)
    }

    /// fnm の default エイリアスから既定 Node 版を得る。
    private static func fnmDefaultNodeVersion() -> String? {
        let aliasFile = fnmRootDirectory().appendingPathComponent("aliases/default", isDirectory: false)
        return trimmedFileContents(aliasFile)
    }

    // MARK: - mise

    /// mise がインストールした Node 版ごとの global-npm を探す。
    private static func misePaths() -> [String] {
        let versionsRoot = miseDataDirectory().appendingPathComponent("installs/node", isDirectory: true)
        return scanFlatBinLayout(
            versionsRoot: versionsRoot,
            preferredVersion: homeToolVersionsNodeVersion()
        )
    }

    /// MISE_DATA_DIR またはデフォルトの mise データルートを返す。
    private static func miseDataDirectory() -> URL {
        if let env = ProcessInfo.processInfo.environment["MISE_DATA_DIR"], !env.isEmpty {
            return URL(fileURLWithPath: env, isDirectory: true)
        }
        return FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".local/share/mise", isDirectory: true)
    }

    // MARK: - Volta

    /// Volta の image/node 配下から global-npm を列挙する。
    private static func voltaPaths() -> [String] {
        let versionsRoot = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".volta/tools/image/node", isDirectory: true)
        return scanFlatBinLayout(
            versionsRoot: versionsRoot,
            preferredVersion: voltaPinnedNodeVersion()
        )
    }

    /// platform.json から Volta がピン留めした Node 版を読む。
    private static func voltaPinnedNodeVersion() -> String? {
        let platformFile = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".volta/tools/user/platform.json", isDirectory: false)
        guard
            let text = try? String(contentsOf: platformFile, encoding: .utf8),
            let match = text.firstMatch(of: #/"node"\s*:\s*"([^"]+)"/#)
        else { return nil }
        return String(match.1)
    }

    // MARK: - asdf

    /// asdf の nodejs インストール先をフラットレイアウトで走査する。
    private static func asdfPaths() -> [String] {
        let versionsRoot = asdfDataDirectory().appendingPathComponent("installs/nodejs", isDirectory: true)
        return scanFlatBinLayout(
            versionsRoot: versionsRoot,
            preferredVersion: homeToolVersionsNodeVersion()
        )
    }

    /// ASDF_DATA_DIR または `~/.asdf` をデータルートとして返す。
    private static func asdfDataDirectory() -> URL {
        if let env = ProcessInfo.processInfo.environment["ASDF_DATA_DIR"], !env.isEmpty {
            return URL(fileURLWithPath: env, isDirectory: true)
        }
        return FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".asdf", isDirectory: true)
    }

    // MARK: - n

    /// `n` が管理する Node 版ディレクトリから global-npm を探す。
    private static func nPaths() -> [String] {
        let versionsRoot = nPrefixDirectory().appendingPathComponent("n/versions/node", isDirectory: true)
        return scanFlatBinLayout(
            versionsRoot: versionsRoot,
            preferredVersion: nActiveNodeVersion()
        )
    }

    /// N_PREFIX または既存の n ディレクトリからプレフィックスルートを決める。
    private static func nPrefixDirectory() -> URL {
        if let env = ProcessInfo.processInfo.environment["N_PREFIX"], !env.isEmpty {
            return URL(fileURLWithPath: env, isDirectory: true)
        }
        let home = FileManager.default.homeDirectoryForCurrentUser
        let fileManager = FileManager.default
        let candidates = [
            home.appendingPathComponent(".n", isDirectory: true),
            URL(fileURLWithPath: "/usr/local", isDirectory: true),
        ]
        for candidate in candidates {
            let versions = candidate.appendingPathComponent("n/versions/node", isDirectory: true)
            if fileManager.fileExists(atPath: versions.path) {
                return candidate
            }
        }
        return URL(fileURLWithPath: "/usr/local", isDirectory: true)
    }

    /// シンボリックリンク先から `n` が指しているアクティブ Node 版を得る。
    private static func nActiveNodeVersion() -> String? {
        let nodeBin = nPrefixDirectory().appendingPathComponent("bin/node", isDirectory: false)
        let fileManager = FileManager.default
        guard fileManager.isExecutableFile(atPath: nodeBin.path) else { return nil }
        let resolved = nodeBin.resolvingSymlinksInPath().path
        let marker = "/n/versions/node/"
        guard let range = resolved.range(of: marker) else { return nil }
        let after = resolved[range.upperBound...]
        guard let slash = after.firstIndex(of: "/") else { return nil }
        return String(after[..<slash])
    }

    // MARK: - Shared scans

    /// `版/bin/global-npm` のフラット構造を走査し優先版を先頭に並べる。
    private static func scanFlatBinLayout(versionsRoot: URL, preferredVersion: String?) -> [String] {
        let fileManager = FileManager.default
        guard let versionNames = try? fileManager.contentsOfDirectory(atPath: versionsRoot.path) else {
            return []
        }

        var byVersion: [String: String] = [:]
        for name in versionNames {
            let candidate = versionsRoot
                .appendingPathComponent(name, isDirectory: true)
                .appendingPathComponent("bin/global-npm", isDirectory: false)
            if fileManager.isExecutableFile(atPath: candidate.path) {
                byVersion[name] = candidate.path
            }
        }
        return orderedExecutablePaths(byVersion: byVersion, preferredVersion: preferredVersion)
    }

    /// 版配下に installation/bin/global-npm があるネスト構造を走査する。
    private static func scanNestedBinLayout(
        versionsRoot: URL,
        installationComponent: String,
        preferredVersion: String?
    ) -> [String] {
        let fileManager = FileManager.default
        guard let versionNames = try? fileManager.contentsOfDirectory(atPath: versionsRoot.path) else {
            return []
        }

        var byVersion: [String: String] = [:]
        for name in versionNames {
            let candidate = versionsRoot
                .appendingPathComponent(name, isDirectory: true)
                .appendingPathComponent(installationComponent, isDirectory: true)
                .appendingPathComponent("bin/global-npm", isDirectory: false)
            if fileManager.isExecutableFile(atPath: candidate.path) {
                byVersion[name] = candidate.path
            }
        }
        return orderedExecutablePaths(byVersion: byVersion, preferredVersion: preferredVersion)
    }

    /// 優先版を先頭にし、残りを数値降順で並べた実行パス配列を返す。
    private static func orderedExecutablePaths(
        byVersion: [String: String],
        preferredVersion: String?
    ) -> [String] {
        guard !byVersion.isEmpty else { return [] }

        var ordered: [String] = []
        if let preferredVersion, let path = matchVersion(preferredVersion, in: byVersion) {
            ordered.append(path)
        }
        let rest = byVersion
            .filter { !ordered.contains($0.value) }
            .sorted { $0.key.compare($1.key, options: .numeric) == .orderedDescending }
            .map(\.value)
        ordered.append(contentsOf: rest)
        return ordered
    }

    /// v 接頭辞の差を吸収して優先版キーに対応するパスを探す。
    private static func matchVersion(_ preferred: String, in byVersion: [String: String]) -> String? {
        let stripped = preferred.hasPrefix("v") ? String(preferred.dropFirst()) : preferred
        let candidates = [preferred, stripped, "v\(stripped)"]
        for key in candidates {
            if let path = byVersion[key] {
                return path
            }
        }
        return nil
    }

    /// ホームの `.tool-versions` から node/nodejs の版を読む。
    private static func homeToolVersionsNodeVersion() -> String? {
        let file = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".tool-versions", isDirectory: false)
        guard let text = try? String(contentsOf: file, encoding: .utf8) else { return nil }
        for line in text.split(separator: "\n") {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("nodejs "), let version = trimmed.split(separator: " ").dropFirst().first {
                return String(version)
            }
            if trimmed.hasPrefix("node "), let version = trimmed.split(separator: " ").dropFirst().first {
                return String(version)
            }
        }
        return nil
    }

    /// ファイル内容をトリムし、空なら nil を返す。
    private static func trimmedFileContents(_ url: URL) -> String? {
        guard let raw = try? String(contentsOf: url, encoding: .utf8) else { return nil }
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    // MARK: - Labels

    /// パス中のマーカー直後の版ディレクトリ名から UI 用ラベルを組み立てる。
    private static func labelAfterMarker(_ path: String, marker: String, manager: String) -> String? {
        guard let range = path.range(of: marker) else { return nil }
        let after = path[range.upperBound...]
        guard let slash = after.firstIndex(of: "/") else { return nil }
        let version = String(after[..<slash])
        guard !version.isEmpty else { return nil }
        return "\(manager) · Node \(version)"
    }

    /// 開始・終了マーカー間の版文字列から UI 用ラベルを組み立てる。
    private static func labelBetween(_ path: String, start: String, end: String, manager: String) -> String? {
        guard let startRange = path.range(of: start) else { return nil }
        let afterStart = path[startRange.upperBound...]
        guard let endRange = afterStart.range(of: end) else { return nil }
        let version = String(afterStart[..<endRange.lowerBound])
        guard !version.isEmpty else { return nil }
        return "\(manager) · Node \(version)"
    }

    // MARK: - Node PATH (global-composer 等)

    /// 子プロセスの PATH に足す、実行可能な `node` を含む bin ディレクトリを優先順で列挙する。
    static func nodeBinaryDirectoriesForProcessEnvironment() -> [String] {
        var ordered: [String] = []
        var seen = Set<String>()

        // bin 内に実行可能な node があれば重複なく ordered に追加する。
        func appendIfNode(in binDir: String) {
            guard seen.insert(binDir).inserted else { return }
            let node = URL(fileURLWithPath: binDir).appendingPathComponent("node", isDirectory: false).path
            guard FileManager.default.isExecutableFile(atPath: node) else { return }
            ordered.append(binDir)
        }

        for npm in distinctExecutablePaths() {
            appendIfNode(in: URL(fileURLWithPath: npm).deletingLastPathComponent().path)
        }
        for dir in allVersionManagerNodeBinDirectories() {
            appendIfNode(in: dir)
        }
        for dir in ["/opt/homebrew/bin", "/usr/local/bin"] {
            appendIfNode(in: dir)
        }
        return ordered
    }

    /// 各バージョン管理ツールの Node 用 bin ディレクトリを結合する。
    private static func allVersionManagerNodeBinDirectories() -> [String] {
        flatNodeBinDirectories(versionsRoot: nvmVersionsNodeDirectory(), preferredVersion: nvmDefaultNodeVersion())
            + nestedNodeBinDirectories(
                versionsRoot: fnmRootDirectory().appendingPathComponent("node-versions", isDirectory: true),
                installationComponent: "installation",
                preferredVersion: fnmDefaultNodeVersion()
            )
            + flatNodeBinDirectories(
                versionsRoot: miseDataDirectory().appendingPathComponent("installs/node", isDirectory: true),
                preferredVersion: homeToolVersionsNodeVersion()
            )
            + flatNodeBinDirectories(
                versionsRoot: FileManager.default.homeDirectoryForCurrentUser
                    .appendingPathComponent(".volta/tools/image/node", isDirectory: true),
                preferredVersion: voltaPinnedNodeVersion()
            )
            + flatNodeBinDirectories(
                versionsRoot: asdfDataDirectory().appendingPathComponent("installs/nodejs", isDirectory: true),
                preferredVersion: homeToolVersionsNodeVersion()
            )
            + flatNodeBinDirectories(
                versionsRoot: nPrefixDirectory().appendingPathComponent("n/versions/node", isDirectory: true),
                preferredVersion: nActiveNodeVersion()
            )
    }

    /// フラットな `版/bin` から node が実行可能なディレクトリを収集する。
    private static func flatNodeBinDirectories(versionsRoot: URL, preferredVersion: String?) -> [String] {
        let fileManager = FileManager.default
        guard let versionNames = try? fileManager.contentsOfDirectory(atPath: versionsRoot.path) else {
            return []
        }
        var byVersion: [String: String] = [:]
        for name in versionNames {
            let binDir = versionsRoot
                .appendingPathComponent(name, isDirectory: true)
                .appendingPathComponent("bin", isDirectory: true)
            let node = binDir.appendingPathComponent("node", isDirectory: false)
            if fileManager.isExecutableFile(atPath: node.path) {
                byVersion[name] = binDir.path
            }
        }
        return orderedBinDirectories(byVersion: byVersion, preferredVersion: preferredVersion)
    }

    /// installation 配下の bin から node 用ディレクトリをネスト走査で集める。
    private static func nestedNodeBinDirectories(
        versionsRoot: URL,
        installationComponent: String,
        preferredVersion: String?
    ) -> [String] {
        let fileManager = FileManager.default
        guard let versionNames = try? fileManager.contentsOfDirectory(atPath: versionsRoot.path) else {
            return []
        }
        var byVersion: [String: String] = [:]
        for name in versionNames {
            let binDir = versionsRoot
                .appendingPathComponent(name, isDirectory: true)
                .appendingPathComponent(installationComponent, isDirectory: true)
                .appendingPathComponent("bin", isDirectory: true)
            let node = binDir.appendingPathComponent("node", isDirectory: false)
            if fileManager.isExecutableFile(atPath: node.path) {
                byVersion[name] = binDir.path
            }
        }
        return orderedBinDirectories(byVersion: byVersion, preferredVersion: preferredVersion)
    }

    /// 優先 Node 版の bin を先頭に、残りを版番号降順で並べる。
    private static func orderedBinDirectories(byVersion: [String: String], preferredVersion: String?) -> [String] {
        guard !byVersion.isEmpty else { return [] }
        var ordered: [String] = []
        if let preferredVersion, let binDir = matchVersion(preferredVersion, in: byVersion) {
            ordered.append(binDir)
        }
        let rest = byVersion
            .filter { !ordered.contains($0.value) }
            .sorted { $0.key.compare($1.key, options: .numeric) == .orderedDescending }
            .map(\.value)
        ordered.append(contentsOf: rest)
        return ordered
    }
}
