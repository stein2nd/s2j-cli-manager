import AppKit
import CLIManagerMaintenance
import XCTest

final class CozyBrewLinkingTests: XCTestCase {
    func testInstallPathConstants() {
        XCTAssertEqual(CozyBrewLinking.preferredApplicationsPath, "/Applications/S2J Cozy Brew.app")
        XCTAssertEqual(CozyBrewLinking.legacyApplicationsPath, "/Applications/CozyBrew.app")
        XCTAssertEqual(CozyBrewLinking.cozyBrewBundleIdentifier, "com.s2j.CozyBrew")
    }

    func testStandardInstallURLPrefersOfficialApplicationName() {
        let url = CozyBrewLinking.standardInstallURL(fileManager: OrderedInstallFileManager(mode: .bothExist))
        XCTAssertEqual(url?.path, CozyBrewLinking.preferredApplicationsPath)
    }

    func testStandardInstallURLFallsBackToLegacyApplicationName() {
        let url = CozyBrewLinking.standardInstallURL(fileManager: OrderedInstallFileManager(mode: .legacyOnly))
        XCTAssertEqual(url?.path, CozyBrewLinking.legacyApplicationsPath)
    }

    func testOpenCozyBrewAppReturnsFalseWhenNotInstalled() {
        let opened = CozyBrewLinking.openCozyBrewApp(
            fileManager: OrderedInstallFileManager(mode: .none),
            workspace: MissingBundleWorkspace()
        )
        XCTAssertFalse(opened)
    }
}

private final class MissingBundleWorkspace: NSWorkspace, @unchecked Sendable {
    override func urlForApplication(withBundleIdentifier _: String) -> URL? {
        nil
    }
}

private final class OrderedInstallFileManager: FileManager, @unchecked Sendable {
    enum Mode {
        case bothExist
        case legacyOnly
        case none
    }

    private let mode: Mode

    init(mode: Mode) {
        self.mode = mode
    }

    override func fileExists(atPath path: String) -> Bool {
        switch path {
        case CozyBrewLinking.preferredApplicationsPath:
            mode == .bothExist
        case CozyBrewLinking.legacyApplicationsPath:
            mode == .bothExist || mode == .legacyOnly
        default:
            false
        }
    }
}
