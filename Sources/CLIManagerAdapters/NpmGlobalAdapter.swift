import CLIManagerCore
import Foundation

/// global-npm check のパース結果と取得時刻・生ログをまとめる。
public struct NpmCheckResult: Sendable, Equatable {
    /// アップデート候補パッケージ一覧。
    public var packages: [OutdatedPackage]
    /// パースした日時。
    public var parsedAt: Date
    /// パースに使った生出力（任意）。
    public var rawLog: String?

    /// パッケージ一覧と任意でパース時刻・生ログを指定して作る。
    public init(packages: [OutdatedPackage], parsedAt: Date = .init(), rawLog: String? = nil) {
        self.packages = packages
        self.parsedAt = parsedAt
        self.rawLog = rawLog
    }
}

/// 現在版と希望版を持つ古い npm グローバルパッケージの 1 件。
public struct OutdatedPackage: Sendable, Equatable, Identifiable {
    /// SwiftUI 等の一覧で使う一意識別子（パッケージ名と同一）。
    public var id: String {
        name
    }

    /// パッケージ名。
    public let name: String
    /// 現在インストールされている版。
    public let current: String?
    /// アップデート先として示された版。
    public let wanted: String?

    /// 名前と現在版・希望版から 1 件のアップデート候補を作る。
    public init(name: String, current: String?, wanted: String?) {
        self.name = name
        self.current = current
        self.wanted = wanted
    }
}

/// npm audit の未解決件数と JSON 生データ・取得時刻。
public struct NpmAuditResult: Sendable, Equatable {
    /// 開いている（未対応の）脆弱性の件数。
    public let openCount: Int
    /// audit コマンドの JSON 生出力。
    public let rawJSON: String
    /// 結果を取得した日時。
    public let parsedAt: Date
}

/// グローバル npm CLI（list / check / update 等）を実行する抽象。
public protocol NpmGlobalAdapter: Sendable {
    /// グローバルにインストールされた npm パッケージ一覧を取得する。
    func runList() async throws -> [GlobalPackageRow]
    /// 更新可能なパッケージを check する。
    func runCheck() async throws -> NpmCheckResult
    /// global-npm update を実行する。
    func runUpdate() async throws -> ProcessResult
    /// global-npm install を実行する。
    func runInstall() async throws -> ProcessResult
    /// 指定パッケージをグローバルからアンインストールする。
    func runUninstallGlobal(name: String) async throws -> ProcessResult
    /// 指定パッケージを希望版へアップグレードする。
    func runUpgradePackage(name: String, wanted: String?) async throws -> ProcessResult
    /// npm audit を JSON 形式で実行し結果を返す。
    func runAuditJSON() async throws -> NpmAuditResult
}

/// 実プロセス経由で global-npm / npm コマンドを実行するアダプタ。
public struct GlobalNpmProcessAdapter: NpmGlobalAdapter {
    private let globalNpmPath: String
    private let npmPath: String
    private let setupDir: URL

    /// 実行ファイルパスとセットアップディレクトリを環境から解決して初期化する。
    public init(
        globalNpmPath: String? = nil,
        npmPath: String? = nil,
        setupDir: URL? = nil
    ) {
        self.globalNpmPath = globalNpmPath ?? ProcessRunner.resolveExecutable("global-npm") ?? "global-npm"
        self.npmPath = npmPath ?? ProcessRunner.resolveExecutable("npm") ?? "npm"
        let envDir = ProcessInfo.processInfo.environment["GLOBAL_NPM_SETUP_DIR"]
        if let setupDir {
            self.setupDir = setupDir
        } else if let envDir, !envDir.isEmpty {
            self.setupDir = URL(fileURLWithPath: envDir, isDirectory: true)
        } else {
            self.setupDir = FileManager.default.homeDirectoryForCurrentUser
                .appendingPathComponent(".config/global-npm", isDirectory: true)
        }
    }

    /// global-npm 実行用に PATH とセットアップディレクトリを整えた環境変数を作る。
    private func npmProcessEnvironment() -> [String: String] {
        var env = ProcessRunner.environment(forScriptExecutable: globalNpmPath)
        env["GLOBAL_NPM_SETUP_DIR"] = setupDir.path
        return env
    }

    public func runList() async throws -> [GlobalPackageRow] {
        var result = try await runListProcess(preferJSON: true)
        if result.exitCode == 1 {
            result = try await runListProcess(preferJSON: false)
        }
        guard result.succeeded else {
            throw CLIManagerError.processFailed(
                command: "global-npm list",
                exitCode: result.exitCode,
                log: result.combinedLog
            )
        }
        return NpmListParser.parse(result.stdout)
    }

    /// JSON 優先で global-npm list プロセスを起動する。
    private func runListProcess(preferJSON: Bool) async throws -> ProcessResult {
        var arguments = ["list"]
        if preferJSON {
            arguments += ["--format", "json"]
        }
        return try await ProcessRunner.run(
            executable: globalNpmPath,
            arguments: arguments,
            environment: npmProcessEnvironment()
        )
    }

    public func runCheck() async throws -> NpmCheckResult {
        var result = try await runCheckProcess(preferJSON: true)
        if result.exitCode == 1 {
            result = try await runCheckProcess(preferJSON: false)
        }
        return try parseCheckResult(from: result)
    }

    /// JSON 優先で global-npm check プロセスを起動する。
    private func runCheckProcess(preferJSON: Bool) async throws -> ProcessResult {
        var arguments = ["check"]
        if preferJSON {
            arguments += ["--format", "json"]
        }
        return try await ProcessRunner.run(
            executable: globalNpmPath,
            arguments: arguments,
            environment: npmProcessEnvironment()
        )
    }

    /// check 出力をパースし失敗時はエラーにする。
    private func parseCheckResult(from result: ProcessResult) throws -> NpmCheckResult {
        let stdout = result.stdout.trimmingCharacters(in: .whitespacesAndNewlines)
        let logForParse = stdout.isEmpty ? CLIOutputSanitizer.combinedOutput(result) : result.stdout
        let packages = NpmCheckParser.parse(logForParse)
        if packages.isEmpty, !result.succeeded {
            throw CLIManagerError.parseFailed(
                command: "global-npm check",
                log: CLIOutputSanitizer.combinedOutput(result)
            )
        }
        return NpmCheckResult(packages: packages, parsedAt: .init(), rawLog: logForParse)
    }

    public func runUpdate() async throws -> ProcessResult {
        let result = try await ProcessRunner.run(
            executable: globalNpmPath,
            arguments: ["update"],
            environment: npmProcessEnvironment()
        )
        guard result.succeeded else {
            throw CLIManagerError.processFailed(
                command: "global-npm update",
                exitCode: result.exitCode,
                log: result.combinedLog
            )
        }
        return result
    }

    public func runInstall() async throws -> ProcessResult {
        let result = try await ProcessRunner.run(
            executable: globalNpmPath,
            arguments: ["install"],
            environment: npmProcessEnvironment()
        )
        guard result.succeeded else {
            throw CLIManagerError.processFailed(
                command: "global-npm install",
                exitCode: result.exitCode,
                log: result.combinedLog
            )
        }
        return result
    }

    public func runUninstallGlobal(name: String) async throws -> ProcessResult {
        let result = try await runRemovePackage(name: name)
        guard result.succeeded else {
            if result.exitCode == 1 {
                return try await runUninstallGlobalLegacy(name: name)
            }
            throw CLIManagerError.processFailed(
                command: "global-npm remove \(name)",
                exitCode: result.exitCode,
                log: result.combinedLog
            )
        }
        return result
    }

    /// global-npm remove でパッケージ削除を試みる。
    private func runRemovePackage(name: String) async throws -> ProcessResult {
        try await ProcessRunner.run(
            executable: globalNpmPath,
            arguments: ["remove", name],
            environment: npmProcessEnvironment()
        )
    }

    /// `npm uninstall -g` によるレガシーなグローバル削除にフォールバックする。
    private func runUninstallGlobalLegacy(name: String) async throws -> ProcessResult {
        let result = try await ProcessRunner.run(
            executable: npmPath,
            arguments: ["uninstall", "-g", name],
            environment: npmProcessEnvironment()
        )
        guard result.succeeded else {
            throw CLIManagerError.processFailed(
                command: "npm uninstall -g \(name)",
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
            executable: globalNpmPath,
            arguments: arguments,
            environment: npmProcessEnvironment()
        )
        guard result.succeeded else {
            if result.exitCode == 1 {
                return try await runUpgradePackageLegacy(name: name, wanted: wanted)
            }
            throw CLIManagerError.processFailed(
                command: "global-npm upgrade \(name)",
                exitCode: result.exitCode,
                log: result.combinedLog
            )
        }
        return result
    }

    /// `npm install -g` または update+install によるレガシーアップグレードにフォールバックする。
    private func runUpgradePackageLegacy(name: String, wanted: String?) async throws -> ProcessResult {
        if let wanted, !wanted.isEmpty {
            let spec = "\(name)@\(wanted)"
            let result = try await ProcessRunner.run(
                executable: npmPath,
                arguments: ["install", "-g", spec],
                environment: npmProcessEnvironment()
            )
            guard result.succeeded else {
                throw CLIManagerError.processFailed(
                    command: "npm install -g \(spec)",
                    exitCode: result.exitCode,
                    log: result.combinedLog
                )
            }
            return result
        }
        _ = try await runUpdate()
        return try await runInstall()
    }

    public func runAuditJSON() async throws -> NpmAuditResult {
        let result = try await ProcessRunner.run(
            executable: npmPath,
            arguments: ["audit", "--json"],
            environment: npmProcessEnvironment(),
            workingDirectory: setupDir
        )
        let open = NpmAuditParser.openCount(from: result.stdout) ?? 0
        return NpmAuditResult(openCount: open, rawJSON: result.stdout, parsedAt: .init())
    }
}

/// npm audit JSON から未対応脆弱性の件数を取り出す。
enum NpmAuditParser {
    /// metadata.vulnerabilities から開いている脆弱性の合計件数を計算する。
    static func openCount(from json: String) -> Int? {
        guard let data = json.data(using: .utf8),
              let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        else { return nil }
        if let meta = root["metadata"] as? [String: Any],
           let vulns = meta["vulnerabilities"] as? [String: Any]
        {
            return vulns.values.compactMap { $0 as? Int ?? (($0 as? [String: Any])?["total"] as? Int) }.reduce(0, +)
        }
        return nil
    }
}
