import CLIManagerCore
import Foundation

public struct NpmCheckResult: Sendable, Equatable {
    public var packages: [OutdatedPackage]
    public var parsedAt: Date
    public var rawLog: String?

    public init(packages: [OutdatedPackage], parsedAt: Date = .init(), rawLog: String? = nil) {
        self.packages = packages
        self.parsedAt = parsedAt
        self.rawLog = rawLog
    }
}

public struct OutdatedPackage: Sendable, Equatable, Identifiable {
    public var id: String {
        name
    }

    public let name: String
    public let current: String?
    public let wanted: String?

    public init(name: String, current: String?, wanted: String?) {
        self.name = name
        self.current = current
        self.wanted = wanted
    }
}

public struct NpmAuditResult: Sendable, Equatable {
    public let openCount: Int
    public let rawJSON: String
    public let parsedAt: Date
}

public protocol NpmGlobalAdapter: Sendable {
    func runList() async throws -> [GlobalPackageRow]
    func runCheck() async throws -> NpmCheckResult
    func runUpdate() async throws -> ProcessResult
    func runInstall() async throws -> ProcessResult
    func runUninstallGlobal(name: String) async throws -> ProcessResult
    func runUpgradePackage(name: String, wanted: String?) async throws -> ProcessResult
    func runAuditJSON() async throws -> NpmAuditResult
}

public struct GlobalNpmProcessAdapter: NpmGlobalAdapter {
    private let globalNpmPath: String
    private let npmPath: String
    private let setupDir: URL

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

    private func runRemovePackage(name: String) async throws -> ProcessResult {
        try await ProcessRunner.run(
            executable: globalNpmPath,
            arguments: ["remove", name],
            environment: npmProcessEnvironment()
        )
    }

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

enum NpmAuditParser {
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
