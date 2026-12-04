import CLIManagerMaintenance
import XCTest

final class MaintenanceStoreStatusTests: XCTestCase {
    func testUserFacingBannerNilWhenAppGroup() {
        unsetenv("S2J_MAINTENANCE_STORE_ROOT")
        guard MaintenanceStoreStatus.activeBackend() == .appGroup else {
            XCTAssertNotNil(MaintenanceStoreStatus.userFacingBanner())
            return
        }
        XCTAssertNil(MaintenanceStoreStatus.userFacingBanner())
    }

    func testBannerForEnvironmentOverride() {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        setenv("S2J_MAINTENANCE_STORE_ROOT", root.path, 1)
        defer {
            unsetenv("S2J_MAINTENANCE_STORE_ROOT")
            try? FileManager.default.removeItem(at: root)
        }
        let banner = MaintenanceStoreStatus.userFacingBanner()
        XCTAssertNotNil(banner)
        XCTAssertTrue(banner?.contains("S2J_MAINTENANCE_STORE_ROOT") == true)
    }
}
