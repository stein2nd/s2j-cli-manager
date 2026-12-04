import Foundation

/// Upgrade / Uninstall の履歴を Application Support 上の JSON に読み書きする。
public struct GlobalOperationHistoryStore: Sendable {
    private static let maxEntries = 500
    private let fileURL: URL

    /// 既定の `operation-history.json` の場所。
    public static var defaultHistoryFileURL: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return base
            .appendingPathComponent("S2JCLIManager", isDirectory: true)
            .appendingPathComponent("operation-history.json")
    }

    /// 既定の保存場所、またはテスト用に指定した JSON パスでストアを開く。
    public init(fileURL: URL? = nil) {
        if let fileURL {
            self.fileURL = fileURL
        } else {
            let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
                ?? FileManager.default.temporaryDirectory
            let directory = base.appendingPathComponent("S2JCLIManager", isDirectory: true)
            self.fileURL = directory.appendingPathComponent("operation-history.json")
        }
    }

    /// 保存済みの操作履歴を新しい順で読み込む。
    public func load() -> [GlobalOperationRecord] {
        guard let data = try? Data(contentsOf: fileURL),
              let records = try? decodeRecords(from: data)
        else {
            return []
        }
        return records.sorted { $0.date > $1.date }
    }

    /// 1 件追記してファイルに保存し、保存後の全件を返す。
    public func append(
        _ record: GlobalOperationRecord,
        to existing: [GlobalOperationRecord]
    ) throws -> [GlobalOperationRecord] {
        var next = existing
        next.insert(record, at: 0)
        try save(next)
        return load()
    }

    /// 件数上限をかけて JSON ファイルへ書き出す。
    private func save(_ records: [GlobalOperationRecord]) throws {
        let directory = fileURL.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let trimmed = Array(records.sorted { $0.date > $1.date }.prefix(Self.maxEntries))
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(trimmed)
        try data.write(to: fileURL, options: [.atomic])
    }

    /// ディスク上の JSON をデコードする。
    private func decodeRecords(from data: Data) throws -> [GlobalOperationRecord] {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode([GlobalOperationRecord].self, from: data)
    }
}
