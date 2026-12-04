import CLIManagerCore
import Foundation

/// npm ワークスペース Environment ペイン用の読取専用スナップショット。
public struct NpmEnvironmentSnapshot: Sendable, Equatable {
    public var globalNpmPath: String?
    public var nodePath: String?
    public var nodeVersion: String?
    public var npmVersion: String?
    public var globalNpmVersion: String?
    public var architectureLabel: String?
    public var globalNpmConfigOutput: String?
    public var setupDirPath: String?
    public var npmPrefix: String?
    public var operationHistoryPath: String
    public var appSupportPath: String

    public init(
        globalNpmPath: String? = nil,
        nodePath: String? = nil,
        nodeVersion: String? = nil,
        npmVersion: String? = nil,
        globalNpmVersion: String? = nil,
        architectureLabel: String? = nil,
        globalNpmConfigOutput: String? = nil,
        setupDirPath: String? = nil,
        npmPrefix: String? = nil,
        operationHistoryPath: String,
        appSupportPath: String
    ) {
        self.globalNpmPath = globalNpmPath
        self.nodePath = nodePath
        self.nodeVersion = nodeVersion
        self.npmVersion = npmVersion
        self.globalNpmVersion = globalNpmVersion
        self.architectureLabel = architectureLabel
        self.globalNpmConfigOutput = globalNpmConfigOutput
        self.setupDirPath = setupDirPath
        self.npmPrefix = npmPrefix
        self.operationHistoryPath = operationHistoryPath
        self.appSupportPath = appSupportPath
    }
}

public enum NpmEnvironmentProbe {
    public static func capture(profile: GlobalSetupProfile?) async -> NpmEnvironmentSnapshot {
        let globalPath = profile?.globalCLIPath
        let setupDir = profile?.setupDir?.path
            ?? ProcessInfo.processInfo.environment["GLOBAL_NPM_SETUP_DIR"]

        let paths = binPathsForProbe(globalNpmPath: globalPath)
        let binDir = globalPath.map { URL(fileURLWithPath: $0).deletingLastPathComponent().path }
        let probeEnv = CLIProbeSupport.environmentWithPrependedPath(binDirectory: binDir)
        async let nodeVersion = CLIProbeSupport.runVersion(executable: paths.node, args: ["-v"], environment: probeEnv)
        async let npmVersion = CLIProbeSupport.runVersion(executable: paths.npm, args: ["-v"], environment: probeEnv)
        async let globalNpmVersion = CLIProbeSupport.runVersion(
            executable: globalPath,
            args: ["--version"],
            environment: probeEnv
        )
        async let configOutput = CLIProbeSupport.runCapturing(
            executable: globalPath,
            args: ["config"],
            environment: probeEnv
        )

        let historyURL = GlobalOperationHistoryStore.defaultHistoryFileURL
        let appSupport = historyURL.deletingLastPathComponent().path

        return await NpmEnvironmentSnapshot(
            globalNpmPath: globalPath,
            nodePath: paths.node,
            nodeVersion: nodeVersion,
            npmVersion: npmVersion,
            globalNpmVersion: globalNpmVersion,
            architectureLabel: CLIProbeSupport.architectureLabel(),
            globalNpmConfigOutput: configOutput,
            setupDirPath: setupDir,
            npmPrefix: CLIProbeSupport.runCapturing(
                executable: paths.npm,
                args: ["prefix", "-g"],
                environment: probeEnv
            ),
            operationHistoryPath: historyURL.path,
            appSupportPath: appSupport
        )
    }

    private struct ProbePaths {
        var node: String?
        var npm: String?
    }

    private static func binPathsForProbe(globalNpmPath: String?) -> ProbePaths {
        guard let globalPath = globalNpmPath else {
            return ProbePaths(node: CLIProbeSupport.which("node"), npm: CLIProbeSupport.which("npm"))
        }
        let binDir = URL(fileURLWithPath: globalPath).deletingLastPathComponent()
        let node = binDir.appendingPathComponent("node").path
        let npm = binDir.appendingPathComponent("npm").path
        return ProbePaths(
            node: FileManager.default.isExecutableFile(atPath: node) ? node : CLIProbeSupport.which("node"),
            npm: FileManager.default.isExecutableFile(atPath: npm) ? npm : CLIProbeSupport.which("npm")
        )
    }
}
