@testable import CLIManagerMaintenance
import Foundation
@_spi(S2JFriend) import S2JMaintenanceStore
import Testing

@Test func bootstrapCreatesEmptySnapshot() throws {
    let storeParent = FileManager.default.temporaryDirectory
        .appendingPathComponent("climanager-maint-\(UUID().uuidString)", isDirectory: true)
    let previous = ProcessInfo.processInfo.environment["S2J_MAINTENANCE_STORE_ROOT"]
    setenv("S2J_MAINTENANCE_STORE_ROOT", storeParent.path, 1)
    defer {
        if let previous {
            setenv("S2J_MAINTENANCE_STORE_ROOT", previous, 1)
        } else {
            unsetenv("S2J_MAINTENANCE_STORE_ROOT")
        }
        try? FileManager.default.removeItem(at: storeParent)
    }

    try MaintenanceStoreBootstrap.ensureStoreReady()
    let url = MaintenanceStorePaths.maintenanceSnapshotURL()
    #expect(FileManager.default.fileExists(atPath: url.path))
}
