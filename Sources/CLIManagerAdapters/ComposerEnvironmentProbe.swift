import CLIManagerCore
import Foundation

/// Composer ワークスペース Environment ペイン用の読取専用スナップショット。
public struct ComposerEnvironmentSnapshot: Sendable, Equatable {
    public var globalComposerPath: String?
    public var phpPath: String?
    public var composerPath: String?
    public var phpVersion: String?
    public var composerVersion: String?
    public var globalComposerVersion: String?
    public var architectureLabel: String?
    public var globalComposerConfigOutput: String?
    public var setupDirPath: String?
    public var composerHomePath: String
    public var operationHistoryPath: String
    public var appSupportPath: String

    public init(
        globalComposerPath: String? = nil,
        phpPath: String? = nil,
        composerPath: String? = nil,
        phpVersion: String? = nil,
        composerVersion: String? = nil,
        globalComposerVersion: String? = nil,
        architectureLabel: String? = nil,
        globalComposerConfigOutput: String? = nil,
        setupDirPath: String? = nil,
        composerHomePath: String,
        operationHistoryPath: String,
        appSupportPath: String
    ) {
        self.globalComposerPath = globalComposerPath
        self.phpPath = phpPath
        self.composerPath = composerPath
        self.phpVersion = phpVersion
        self.composerVersion = composerVersion
        self.globalComposerVersion = globalComposerVersion
        self.architectureLabel = architectureLabel
        self.globalComposerConfigOutput = globalComposerConfigOutput
        self.setupDirPath = setupDirPath
        self.composerHomePath = composerHomePath
        self.operationHistoryPath = operationHistoryPath
        self.appSupportPath = appSupportPath
    }
}

public enum ComposerEnvironmentProbe {
    public static func capture(profile: GlobalSetupProfile?) async -> ComposerEnvironmentSnapshot {
        let globalPath = profile?.globalCLIPath
        let setupDir = profile?.setupDir?.path
            ?? ProcessInfo.processInfo.environment["GLOBAL_COMPOSER_SETUP_DIR"]

        let composerHome: String = {
            if let env = ProcessInfo.processInfo.environment["COMPOSER_HOME"], !env.isEmpty {
                return env
            }
            return FileManager.default.homeDirectoryForCurrentUser
                .appendingPathComponent(".composer", isDirectory: true)
                .path
        }()

        let paths = binPathsForProbe(globalComposerPath: globalPath)

        async let phpVersion = CLIProbeSupport.runVersion(executable: paths.php, args: ["-v"])
        async let composerVersion = CLIProbeSupport.runVersion(executable: paths.composer, args: ["--version"])
        async let globalComposerVersion = CLIProbeSupport.runVersion(executable: globalPath, args: ["--version"])
        async let configOutput = CLIProbeSupport.runCapturing(executable: globalPath, args: ["config"])

        let historyURL = GlobalOperationHistoryStore.defaultHistoryFileURL
        let appSupport = historyURL.deletingLastPathComponent().path

        return await ComposerEnvironmentSnapshot(
            globalComposerPath: globalPath,
            phpPath: paths.php,
            composerPath: paths.composer,
            phpVersion: phpVersion,
            composerVersion: composerVersion,
            globalComposerVersion: globalComposerVersion,
            architectureLabel: CLIProbeSupport.architectureLabel(),
            globalComposerConfigOutput: configOutput,
            setupDirPath: setupDir,
            composerHomePath: composerHome,
            operationHistoryPath: historyURL.path,
            appSupportPath: appSupport
        )
    }

    private struct ProbePaths {
        var php: String?
        var composer: String?
    }

    private static func binPathsForProbe(globalComposerPath: String?) -> ProbePaths {
        guard let globalPath = globalComposerPath else {
            return ProbePaths(php: CLIProbeSupport.which("php"), composer: CLIProbeSupport.which("composer"))
        }
        let binDir = URL(fileURLWithPath: globalPath).deletingLastPathComponent()
        let php = binDir.appendingPathComponent("php").path
        let composer = binDir.appendingPathComponent("composer").path
        let resolvedPHP = FileManager.default.isExecutableFile(atPath: php)
            ? php
            : CLIProbeSupport.which("php")
        let resolvedComposer = FileManager.default.isExecutableFile(atPath: composer)
            ? composer
            : CLIProbeSupport.which("composer")
        return ProbePaths(php: resolvedPHP, composer: resolvedComposer)
    }
}
