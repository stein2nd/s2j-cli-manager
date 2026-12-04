import CLIManagerAdapters
@_spi(S2JFriend) import S2JMaintenanceStore

/// npm / Composer のメンテナンス更新を Store 準備付きでまとめて実行する窓口。
public enum MaintenanceRefreshFacade {
    /// グローバル npm のチェック結果をスナップショットに反映する。
    public static func refreshNpm(adapter: NpmGlobalAdapter) async throws {
        try await performRefresh {
            try await EcosystemMaintenanceCoordinator.refreshNpm(adapter: adapter, merger: $0)
        }
    }

    /// グローバル Composer のチェック結果をスナップショットに反映する。
    public static func refreshComposer(adapter: ComposerGlobalAdapter) async throws {
        try await performRefresh {
            try await EcosystemMaintenanceCoordinator.refreshComposer(adapter: adapter, merger: $0)
        }
    }

    /// Store を用意してからリフレッシュを実行し、欠落スナップショット時は作り直して再試行する。
    private static func performRefresh(
        _ refresh: (MaintenanceSnapshotMerger) async throws -> Void
    ) async throws {
        try MaintenanceStoreBootstrap.ensureStoreReady()
        let merger = MaintenanceSnapshotMerger()
        do {
            try await refresh(merger)
        } catch {
            guard MaintenanceStoreBootstrap.isMissingSnapshotFileError(error) else {
                throw error
            }
            try MaintenanceStoreBootstrap.recreateSnapshotIfNeeded()
            try await refresh(merger)
        }
    }
}
