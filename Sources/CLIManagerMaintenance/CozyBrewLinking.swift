import AppKit
import Foundation

/// CozyBrew アプリおよびカスタム URL スキームでセキュリティ画面へ遷移する。
public enum CozyBrewLinking {
    /// セキュリティ画面を開くための `s2j-cozy-brew` URL。
    public static let securityURL = URL(string: "s2j-cozy-brew://open/security")!

    /// デフォルトブラウザ相当で CozyBrew のセキュリティ URL を開く。
    public static func openSecurity() {
        NSWorkspace.shared.open(securityURL)
    }

    /// `/Applications` にある CozyBrew.app を起動する。
    public static func openCozyBrewApp() {
        let appURL = URL(fileURLWithPath: "/Applications/CozyBrew.app")
        NSWorkspace.shared.openApplication(at: appURL, configuration: .init())
    }
}
