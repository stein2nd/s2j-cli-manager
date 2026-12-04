import Foundation
import S2JMaintenanceStore

/// CLI Manager 向けに Maintenance Store の保存先と利用状況を判定し、ユーザー向け文言を組み立てる。
public enum MaintenanceStoreStatus {
    /// Maintenance Store が実際に使っているバックエンド種別。
    public enum Backend: String, Sendable, Equatable {
        case appGroup
        case applicationSupportFallback
        case environmentOverride
    }

    /// 現在有効な Store バックエンドを返す。
    public static func activeBackend(fileManager: FileManager = .default) -> Backend {
        if let override = ProcessInfo.processInfo.environment["S2J_MAINTENANCE_STORE_ROOT"],
           !override.isEmpty
        {
            return .environmentOverride
        }
        let groupID = MaintenanceStorePaths.appGroupIdentifier
        if let container = fileManager.containerURL(forSecurityApplicationGroupIdentifier: groupID),
           fileManager.isWritableFile(atPath: container.path)
        {
            return .appGroup
        }
        return .applicationSupportFallback
    }

    /// App Group 未使用など、ユーザーに見せるべき注意バナー文言。不要なら `nil`。
    public static func userFacingBanner(fileManager: FileManager = .default) -> String? {
        switch activeBackend(fileManager: fileManager) {
        case .appGroup:
            return nil
        case .applicationSupportFallback:
            let storePath = MaintenanceStorePaths.maintenanceSnapshotURL(fileManager: fileManager).path
            return """
            Maintenance Store は App Group「\(MaintenanceStorePaths.appGroupIdentifier)」を使っていません（フォールバック先に読み書きしています）。
            現在の Store: \(storePath)
            Apple Developer で App Group を作成し com.s2j.CozyBrew / com.s2j.CLIManager の両方に付与したうえで、
            S2J Cozy Brew と S2J CLI Manager を再ビルド・再インストールしてください。
            """
        case .environmentOverride:
            return "Maintenance Store: 環境変数 S2J_MAINTENANCE_STORE_ROOT が有効です（開発用オーバーライド）。"
        }
    }

    /// メンテナンス画面などに付与する Store パスと状態の説明サフィックス。
    public static func maintenanceContextSuffix(fileManager: FileManager = .default) -> String {
        switch activeBackend(fileManager: fileManager) {
        case .appGroup:
            let root = MaintenanceStorePaths.storeRoot(fileManager: fileManager).path
            return """
            Store: \(root)/\(MaintenanceStorePaths.snapshotFileName)
            (App Group「\(MaintenanceStorePaths.appGroupIdentifier)」)
            """
        case .applicationSupportFallback, .environmentOverride:
            let storePath = MaintenanceStorePaths.maintenanceSnapshotURL(fileManager: fileManager).path
            return """
            Store: \(storePath)
            ⚠ App Group「\(MaintenanceStorePaths.appGroupIdentifier)」は未使用です。
            S2J Cozy Brew と S2J CLI Manager の Entitlements と Developer 登録を確認してください。
            """
        }
    }
}
