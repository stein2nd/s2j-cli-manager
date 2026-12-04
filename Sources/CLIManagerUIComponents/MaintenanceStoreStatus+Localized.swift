import CLIManagerMaintenance
import Foundation
import S2JMaintenanceStore

public extension MaintenanceStoreStatus {
    /// ローカライズ済みの Maintenance Store 注意バナー（不要なら `nil`）。
    static func localizedUserFacingBanner(fileManager: FileManager = .default) -> String? {
        let groupID = MaintenanceStorePaths.appGroupIdentifier
        switch activeBackend(fileManager: fileManager) {
        case .appGroup:
            return nil
        case .applicationSupportFallback:
            let storePath = MaintenanceStorePaths.maintenanceSnapshotURL(fileManager: fileManager).path
            return CLIManagerL10n.maintenanceStoreFallbackBanner(storePath: storePath, groupID: groupID)
        case .environmentOverride:
            return CLIManagerL10n.maintenanceStoreEnvOverrideBanner
        }
    }

    /// ローカライズ済みの Store パス説明サフィックス。
    static func localizedMaintenanceContextSuffix(fileManager: FileManager = .default) -> String {
        let groupID = MaintenanceStorePaths.appGroupIdentifier
        switch activeBackend(fileManager: fileManager) {
        case .appGroup:
            let root = MaintenanceStorePaths.storeRoot(fileManager: fileManager).path
            let storePath = "\(root)/\(MaintenanceStorePaths.snapshotFileName)"
            return CLIManagerL10n.maintenanceContextAppGroup(storePath: storePath, groupID: groupID)
        case .applicationSupportFallback, .environmentOverride:
            let storePath = MaintenanceStorePaths.maintenanceSnapshotURL(fileManager: fileManager).path
            return CLIManagerL10n.maintenanceContextNonAppGroup(storePath: storePath, groupID: groupID)
        }
    }
}
