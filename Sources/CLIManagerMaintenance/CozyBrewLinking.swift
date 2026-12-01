import AppKit
import Foundation

public enum CozyBrewLinking {
    public static let securityURL = URL(string: "s2j-cozy-brew://open/security")!

    public static func openSecurity() {
        NSWorkspace.shared.open(securityURL)
    }

    public static func openCozyBrewApp() {
        let appURL = URL(fileURLWithPath: "/Applications/CozyBrew.app")
        NSWorkspace.shared.openApplication(at: appURL, configuration: .init())
    }
}
