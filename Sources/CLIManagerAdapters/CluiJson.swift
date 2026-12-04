import Foundation

/// global-npm / global-composer 共通 `schemaVersion: 1` ラッパー JSON。
enum CluiJson {
    static let supportedSchemaVersion = 1

    /// テキストが対応スキーマ版のルート JSON オブジェクトなら辞書として返す。
    static func rootObject(from text: String) -> [String: Any]? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.hasPrefix("{"),
              let data = trimmed.data(using: .utf8),
              let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let version = root["schemaVersion"] as? Int,
              version == supportedSchemaVersion
        else {
            return nil
        }
        return root
    }
}
