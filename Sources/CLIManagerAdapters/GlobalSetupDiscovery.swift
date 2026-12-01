import CLIManagerCore
import Foundation

public enum GlobalSetupDiscovery {
    private static let defaultNpmSetup = ".config/global-npm"
    private static let defaultComposerSetup = ".config/global-composer"

    public static func profiles(for ecosystem: Ecosystem) -> [GlobalSetupProfile] {
        switch ecosystem {
        case .npm:
            npmProfiles()
        case .composer:
            composerProfiles()
        case .brew:
            []
        }
    }

    private static func npmProfiles() -> [GlobalSetupProfile] {
        let setupDir = setupDirectory(envKey: "GLOBAL_NPM_SETUP_DIR", defaultRelative: defaultNpmSetup)
        var profiles: [GlobalSetupProfile] = []
        var seenPaths = Set<String>()

        for path in NodeGlobalNpmDiscovery.distinctExecutablePaths() {
            guard seenPaths.insert(path).inserted else { continue }
            let (title, subtitle) = npmProfileLabels(executable: path)
            profiles.append(
                GlobalSetupProfile(
                    id: "s2j-global-npm:\(path)",
                    title: title,
                    subtitle: subtitle,
                    globalCLIPath: path,
                    setupDir: setupDir,
                    isAvailable: true
                )
            )
        }

        if profiles.isEmpty {
            profiles.append(
                GlobalSetupProfile(
                    id: "s2j-global-npm-missing",
                    title: "S2J Global npm Setup",
                    subtitle: "global-npm が見つかりません (PATH / nvm / fnm / mise / Volta / asdf / n を確認)",
                    globalCLIPath: nil,
                    setupDir: setupDir,
                    isAvailable: false
                )
            )
        }

        return profiles
    }

    private static func composerProfiles() -> [GlobalSetupProfile] {
        let setupDir = setupDirectory(envKey: "GLOBAL_COMPOSER_SETUP_DIR", defaultRelative: defaultComposerSetup)
        var profiles: [GlobalSetupProfile] = []
        var seenPaths = Set<String>()

        for path in distinctGlobalComposerPaths() {
            guard seenPaths.insert(path).inserted else { continue }
            let composerHome = defaultComposerHome().path
            let subtitle = """
            global-composer: \(path)
            GLOBAL_COMPOSER_SETUP_DIR: \(setupDir.path)
            COMPOSER_HOME: \(composerHome)
            """
            profiles.append(
                GlobalSetupProfile(
                    id: "s2j-global-composer:\(path)",
                    title: "S2J Global Composer Setup",
                    subtitle: subtitle,
                    globalCLIPath: path,
                    setupDir: setupDir,
                    isAvailable: true
                )
            )
        }

        if profiles.isEmpty {
            profiles.append(
                GlobalSetupProfile(
                    id: "s2j-global-composer-missing",
                    title: "S2J Global Composer Setup",
                    subtitle: "PATH に global-composer がありません (~/.composer/vendor/bin 等を確認)",
                    globalCLIPath: nil,
                    setupDir: setupDir,
                    isAvailable: false
                )
            )
        }

        return profiles
    }

    private static func distinctGlobalComposerPaths() -> [String] {
        var paths: [String] = []
        let home = FileManager.default.homeDirectoryForCurrentUser
        let vendorBin = home.appendingPathComponent(".composer/vendor/bin/global-composer", isDirectory: false)
        if FileManager.default.isExecutableFile(atPath: vendorBin.path) {
            paths.append(vendorBin.path)
        }
        if let resolved = ProcessRunner.resolveExecutable("global-composer"),
           !paths.contains(resolved)
        {
            paths.append(resolved)
        }
        return paths
    }

    private static func npmProfileLabels(executable: String) -> (String, String?) {
        var title = "S2J Global npm Setup"
        if let nodeLabel = NodeGlobalNpmDiscovery.nodeRuntimeLabel(from: executable) {
            title += " (\(nodeLabel))"
        }
        return (title, nil)
    }

    private static func defaultComposerHome() -> URL {
        if let env = ProcessInfo.processInfo.environment["COMPOSER_HOME"], !env.isEmpty {
            return URL(fileURLWithPath: env, isDirectory: true)
        }
        return FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".composer", isDirectory: true)
    }

    private static func setupDirectory(envKey: String, defaultRelative: String) -> URL {
        if let env = ProcessInfo.processInfo.environment[envKey], !env.isEmpty {
            return URL(fileURLWithPath: env, isDirectory: true)
        }
        return FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(defaultRelative, isDirectory: true)
    }
}
