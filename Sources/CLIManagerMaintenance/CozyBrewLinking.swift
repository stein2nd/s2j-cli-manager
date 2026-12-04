import AppKit
import Foundation

/// S2J Cozy Brew 起動と Custom URL スキーム連携。
public enum CozyBrewLinking {
    /// CozyBrew アプリの Bundle ID (`com.s2j.CozyBrew`)。
    public static let cozyBrewBundleIdentifier = "com.s2j.CozyBrew"

    /// `npm run install:applications` 後の正式インストール先（表示名付き .app）。
    public static let preferredApplicationsPath = "/Applications/S2J Cozy Brew.app"

    /// 旧インストール先（後方互換）。
    public static let legacyApplicationsPath = "/Applications/CozyBrew.app"

    /// セキュリティ画面を開くための `s2j-cozy-brew` URL。
    public static let securityURL = URL(string: "s2j-cozy-brew://open/security")!

    /// リポジトリのインストール手順（アラート誘導用）。
    public static let installGuideURL = URL(string: "https://github.com/stein2nd/s2j-cozy-brew#installation")!

    /// `/Applications` 直下の候補パス（正式名 → 旧名）のうち、存在する最初の URL。
    public static func standardInstallURL(fileManager: FileManager = .default) -> URL? {
        for path in [preferredApplicationsPath, legacyApplicationsPath] {
            let url = URL(fileURLWithPath: path)
            if fileManager.fileExists(atPath: url.path) {
                return url
            }
        }
        return nil
    }

    /// インストール済み Cozy Brew の .app URL。見つからなければ `nil`。
    public static func installedApplicationURL(
        fileManager: FileManager = .default,
        workspace: NSWorkspace = .shared
    ) -> URL? {
        if let url = workspace.urlForApplication(withBundleIdentifier: cozyBrewBundleIdentifier) {
            return url
        }
        return standardInstallURL(fileManager: fileManager)
    }

    /// Custom URL で S2J Cozy Brew の Security 画面を開く。
    public static func openSecurity() {
        NSWorkspace.shared.open(securityURL)
    }

    /// インストール済み S2J Cozy Brew を起動する。見つからなければ `false`（起動は試みない）。
    @discardableResult
    public static func openCozyBrewApp(
        fileManager: FileManager = .default,
        workspace: NSWorkspace = .shared
    ) -> Bool {
        guard let appURL = installedApplicationURL(fileManager: fileManager, workspace: workspace) else {
            return false
        }
        workspace.openApplication(at: appURL, configuration: .init())
        return true
    }

    /// インストール手順（GitHub）を既定ブラウザで開く。
    public static func openInstallGuide(workspace: NSWorkspace = .shared) {
        workspace.open(installGuideURL)
    }
}
