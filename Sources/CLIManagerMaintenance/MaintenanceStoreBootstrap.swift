import Foundation
import S2JMaintenanceStore

/// Maintenance Store のディレクトリと初期スナップショットを用意し、欠落時の復旧を行う。
enum MaintenanceStoreBootstrap {
    private static let encoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }()

    /// `maintenance-snapshot.json` が無いとき空スナップショットを作成する (merge の replace 失敗を防ぐ)。
    static func ensureStoreReady(fileManager: FileManager = .default) throws {
        _ = try MaintenanceStorePaths.ensureStoreDirectory(fileManager: fileManager)
        let url = MaintenanceStorePaths.maintenanceSnapshotURL(fileManager: fileManager)
        guard !fileManager.fileExists(atPath: url.path) else { return }
        let snapshot = MaintenanceSnapshot(schemaVersion: 1, slices: MaintenanceSnapshotSlices())
        let data = try encoder.encode(snapshot)
        try data.write(to: url, options: .atomic)
    }

    /// `replaceItemAt` が「doesn't exist」で落ちたときに、欠落 or 壊れたファイルを作り直す。
    static func recreateSnapshotIfNeeded(fileManager: FileManager = .default) throws {
        let url = MaintenanceStorePaths.maintenanceSnapshotURL(fileManager: fileManager)
        _ = try MaintenanceStorePaths.ensureStoreDirectory(fileManager: fileManager)
        if fileManager.fileExists(atPath: url.path) {
            try? fileManager.removeItem(at: url)
        }
        let snapshot = MaintenanceSnapshot(schemaVersion: 1, slices: MaintenanceSnapshotSlices())
        let data = try encoder.encode(snapshot)
        try data.write(to: url, options: .atomic)
    }

    /// エラーがスナップショットファイル欠落由来かどうかを文言から判定する。
    static func isMissingSnapshotFileError(_ error: Error) -> Bool {
        let message = error.localizedDescription.lowercased()
        return message.contains("maintenance-snapshot.json") && message.contains("doesn't exist")
    }
}
