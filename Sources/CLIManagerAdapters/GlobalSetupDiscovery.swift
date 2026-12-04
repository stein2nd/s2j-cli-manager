import CLIManagerCore
import Foundation

/// エコシステムごとに利用可能なグローバル CLI セットアッププロファイルを列挙する。
public enum GlobalSetupDiscovery {
    private static let defaultNpmSetup = ".config/global-npm"
    private static let defaultComposerSetup = ".config/global-composer"

    /// 指定エコシステム向けのグローバルセットアッププロファイル一覧を返す。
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

    /// global-npm の実行パスとセットアップディレクトリから npm 用プロファイルを組み立てる。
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

    /// global-composer の実行パスと環境情報から Composer 用プロファイルを組み立てる。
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

    /// ホームの vendor/bin と PATH 解決から重複のない global-composer パスを集める。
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

    /// 表示用タイトルと Node ランタイムラベル付きサブタイトルを返す。
    private static func npmProfileLabels(executable: String) -> (String, String?) {
        var title = "S2J Global npm Setup"
        if let nodeLabel = NodeGlobalNpmDiscovery.nodeRuntimeLabel(from: executable) {
            title += " (\(nodeLabel))"
        }
        return (title, nil)
    }

    /// 環境変数またはデフォルトのホーム配下 `.composer` を COMPOSER_HOME として返す。
    private static func defaultComposerHome() -> URL {
        if let env = ProcessInfo.processInfo.environment["COMPOSER_HOME"], !env.isEmpty {
            return URL(fileURLWithPath: env, isDirectory: true)
        }
        return FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".composer", isDirectory: true)
    }

    /// 環境変数またはホーム相対パスからグローバル CLI 用セットアップディレクトリを決める。
    private static func setupDirectory(envKey: String, defaultRelative: String) -> URL {
        if let env = ProcessInfo.processInfo.environment[envKey], !env.isEmpty {
            return URL(fileURLWithPath: env, isDirectory: true)
        }
        return FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(defaultRelative, isDirectory: true)
    }
}
