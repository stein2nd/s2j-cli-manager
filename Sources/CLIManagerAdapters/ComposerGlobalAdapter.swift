import CLIManagerCore
import Foundation

/// global-composer check のパース結果と COMPOSER_HOME・取得時刻をまとめる。
public struct ComposerCheckResult: Sendable, Equatable {
    /// アップデート候補パッケージ一覧。
    public var packages: [OutdatedPackage]
    /// パースした日時。
    public var parsedAt: Date
    /// 出力または設定から得た COMPOSER_HOME パス。
    public var composerHome: String?
}

/// composer audit の未対応件数・生 JSON・スキップ有無。
public struct ComposerAuditResult: Sendable, Equatable {
    /// 開いているアドバイザリの件数。
    public let openCount: Int
    /// audit コマンドの JSON 生出力。
    public let rawJSON: String
    /// composer.json が無く audit をスキップした場合は true。
    public let skipped: Bool
}

/// グローバル Composer CLI を実行する抽象。
public protocol ComposerGlobalAdapter: Sendable {
    /// グローバル Composer パッケージ一覧を取得する。
    func runList() async throws -> [GlobalPackageRow]
    /// 更新可能なパッケージを check する。
    func runCheck() async throws -> ComposerCheckResult
    /// global-composer update を実行する。
    func runUpdate() async throws -> ProcessResult
    /// global-composer install を実行する。
    func runInstall() async throws -> ProcessResult
    /// 指定パッケージをグローバルから削除する。
    func runUninstallGlobal(name: String) async throws -> ProcessResult
    /// 指定パッケージを希望版へアップグレードする。
    func runUpgradePackage(name: String, wanted: String?) async throws -> ProcessResult
    /// composer audit を JSON で実行し結果を返す。
    func runAuditJSON() async throws -> ComposerAuditResult
}

/// 実プロセス経由で global-composer / composer を実行するアダプタ。
public struct GlobalComposerProcessAdapter: ComposerGlobalAdapter {
    private let globalComposerPath: String
    private let composerPath: String
    private let composerHome: URL
    private let setupDir: URL

    /// Composer 実行パス・ホーム・セットアップディレクトリを環境から解決して初期化する。
    public init(
        globalComposerPath: String? = nil,
        composerPath: String? = nil,
        composerHome: URL? = nil,
        setupDir: URL? = nil
    ) {
        self.globalComposerPath = globalComposerPath
            ?? ProcessRunner.resolveExecutable("global-composer")
            ?? "global-composer"
        self.composerPath = composerPath ?? ProcessRunner.resolveExecutable("composer") ?? "composer"
        if let composerHome {
            self.composerHome = composerHome
        } else if let env = ProcessInfo.processInfo.environment["COMPOSER_HOME"], !env.isEmpty {
            self.composerHome = URL(fileURLWithPath: env, isDirectory: true)
        } else {
            self.composerHome = FileManager.default.homeDirectoryForCurrentUser
                .appendingPathComponent(".composer", isDirectory: true)
        }
        let envSetup = ProcessInfo.processInfo.environment["GLOBAL_COMPOSER_SETUP_DIR"]
        if let setupDir {
            self.setupDir = setupDir
        } else if let envSetup, !envSetup.isEmpty {
            self.setupDir = URL(fileURLWithPath: envSetup, isDirectory: true)
        } else {
            self.setupDir = FileManager.default.homeDirectoryForCurrentUser
                .appendingPathComponent(".config/global-composer", isDirectory: true)
        }
    }

    /// Node / PHP の bin を PATH に足し Composer 関連の環境変数を設定する。
    private func composerCLIEnvironment() -> [String: String] {
        var binDirs = [URL(fileURLWithPath: globalComposerPath).deletingLastPathComponent().path]
        binDirs.append(contentsOf: NodeGlobalNpmDiscovery.nodeBinaryDirectoriesForProcessEnvironment())
        binDirs.append(contentsOf: PhpExecutableDiscovery.binDirectoriesForProcessEnvironment())
        var env = ProcessRunner.environment(prependingToPATH: binDirs)
        env["GLOBAL_COMPOSER_SETUP_DIR"] = setupDir.path
        env["COMPOSER_HOME"] = composerHome.path
        return env
    }

    public func runList() async throws -> [GlobalPackageRow] {
        var result = try await runListProcess(preferJSON: true)
        if result.exitCode == 1 {
            result = try await runListProcess(preferJSON: false)
        }
        guard result.succeeded else {
            throw CLIManagerError.processFailed(
                command: "global-composer list",
                exitCode: result.exitCode,
                log: result.combinedLog
            )
        }
        return ComposerListParser.parse(result.stdout, home: composerHome.path)
    }

    /// JSON 優先で global-composer list プロセスを起動する。
    private func runListProcess(preferJSON: Bool) async throws -> ProcessResult {
        var arguments = ["list"]
        if preferJSON {
            arguments += ["--format", "json"]
        }
        return try await ProcessRunner.run(
            executable: globalComposerPath,
            arguments: arguments,
            environment: composerCLIEnvironment()
        )
    }

    public func runCheck() async throws -> ComposerCheckResult {
        var result = try await runCheckProcess(preferJSON: true)
        if result.exitCode == 1 {
            result = try await runCheckProcess(preferJSON: false)
        }
        return try parseCheckResult(from: result)
    }

    /// JSON 優先で global-composer check プロセスを起動する。
    private func runCheckProcess(preferJSON: Bool) async throws -> ProcessResult {
        var arguments = ["check"]
        if preferJSON {
            arguments += ["--format", "json"]
        }
        return try await ProcessRunner.run(
            executable: globalComposerPath,
            arguments: arguments,
            environment: composerCLIEnvironment()
        )
    }

    /// check 出力をパースし COMPOSER_HOME を結果に含める。
    private func parseCheckResult(from result: ProcessResult) throws -> ComposerCheckResult {
        let stdout = result.stdout.trimmingCharacters(in: .whitespacesAndNewlines)
        let logForParse = stdout.isEmpty ? CLIOutputSanitizer.combinedOutput(result) : result.stdout
        let packages = ComposerCheckParser.parse(logForParse)
        if packages.isEmpty, !result.succeeded {
            throw CLIManagerError.parseFailed(
                command: "global-composer check",
                log: CLIOutputSanitizer.combinedOutput(result)
            )
        }
        let home = ComposerCheckParser.composerHome(fromSchemaV1: logForParse) ?? composerHome.path
        return ComposerCheckResult(packages: packages, parsedAt: .init(), composerHome: home)
    }

    public func runUpdate() async throws -> ProcessResult {
        let result = try await ProcessRunner.run(
            executable: globalComposerPath,
            arguments: ["update"],
            environment: composerCLIEnvironment()
        )
        guard result.succeeded else {
            throw CLIManagerError.processFailed(
                command: "global-composer update",
                exitCode: result.exitCode,
                log: result.combinedLog
            )
        }
        return result
    }

    public func runInstall() async throws -> ProcessResult {
        let result = try await ProcessRunner.run(
            executable: globalComposerPath,
            arguments: ["install"],
            environment: composerCLIEnvironment()
        )
        guard result.succeeded else {
            throw CLIManagerError.processFailed(
                command: "global-composer install",
                exitCode: result.exitCode,
                log: result.combinedLog
            )
        }
        return result
    }

    public func runUninstallGlobal(name: String) async throws -> ProcessResult {
        let result = try await ProcessRunner.run(
            executable: globalComposerPath,
            arguments: ["remove", name],
            environment: composerCLIEnvironment()
        )
        guard result.succeeded else {
            if result.exitCode == 1 {
                return try await runUninstallGlobalLegacy(name: name)
            }
            throw CLIManagerError.processFailed(
                command: "global-composer remove \(name)",
                exitCode: result.exitCode,
                log: result.combinedLog
            )
        }
        return result
    }

    /// `composer global remove` によるレガシー削除にフォールバックする。
    private func runUninstallGlobalLegacy(name: String) async throws -> ProcessResult {
        let result = try await ProcessRunner.run(
            executable: composerPath,
            arguments: ["global", "remove", name, "--no-interaction"],
            environment: composerCLIEnvironment()
        )
        guard result.succeeded else {
            throw CLIManagerError.processFailed(
                command: "composer global remove \(name)",
                exitCode: result.exitCode,
                log: result.combinedLog
            )
        }
        return result
    }

    public func runUpgradePackage(name: String, wanted: String?) async throws -> ProcessResult {
        var arguments = ["upgrade", name]
        if let wanted, !wanted.isEmpty {
            arguments += ["--to", wanted]
        }
        let result = try await ProcessRunner.run(
            executable: globalComposerPath,
            arguments: arguments,
            environment: composerCLIEnvironment()
        )
        guard result.succeeded else {
            if result.exitCode == 1 {
                return try await runUpgradePackageLegacy(name: name, wanted: wanted)
            }
            throw CLIManagerError.processFailed(
                command: "global-composer upgrade \(name)",
                exitCode: result.exitCode,
                log: result.combinedLog
            )
        }
        return result
    }

    /// 版指定が無い場合は update+install によるレガシー手順にフォールバックする。
    private func runUpgradePackageLegacy(name: String, wanted: String?) async throws -> ProcessResult {
        if wanted == nil || wanted?.isEmpty == true {
            _ = try await runUpdate()
            return try await runInstall()
        }
        _ = name
        _ = try await runUpdate()
        return try await runInstall()
    }

    public func runAuditJSON() async throws -> ComposerAuditResult {
        let composerJSON = composerHome.appendingPathComponent("composer.json", isDirectory: false)
        let hasProject = FileManager.default.fileExists(atPath: composerJSON.path)
        guard hasProject else {
            return ComposerAuditResult(openCount: 0, rawJSON: "{}", skipped: true)
        }
        let result = try await ProcessRunner.run(
            executable: composerPath,
            arguments: ["audit", "--format=json"],
            environment: composerCLIEnvironment(),
            workingDirectory: composerHome
        )
        let count = ComposerAuditParser.openCount(from: result.stdout) ?? 0
        return ComposerAuditResult(openCount: count, rawJSON: result.stdout, skipped: false)
    }
}

/// composer audit JSON からアドバイザリ件数を数える。
enum ComposerAuditParser {
    /// ルートの advisories 辞書のエントリ数を未対応件数とする。
    static func openCount(from json: String) -> Int? {
        guard let data = json.data(using: .utf8),
              let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let advisories = root["advisories"] as? [String: Any]
        else { return nil }
        return advisories.count
    }
}
