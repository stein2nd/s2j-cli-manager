import CLIManagerAdapters
@_spi(S2JFriend) import S2JMaintenanceStore

public enum MaintenanceRefreshFacade {
    public static func refreshNpm(adapter: NpmGlobalAdapter) async throws {
        try await performRefresh {
            try await EcosystemMaintenanceCoordinator.refreshNpm(adapter: adapter, merger: $0)
        }
    }

    public static func refreshComposer(adapter: ComposerGlobalAdapter) async throws {
        try await performRefresh {
            try await EcosystemMaintenanceCoordinator.refreshComposer(adapter: adapter, merger: $0)
        }
    }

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
