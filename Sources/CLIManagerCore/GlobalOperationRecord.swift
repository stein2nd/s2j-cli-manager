import Foundation

/// ユーザーが行った Upgrade / Uninstall をワークスペース履歴に残すための 1 件分の記録。
public struct GlobalOperationRecord: Codable, Identifiable, Sendable, Hashable {
    /// 操作の種類（Upgrade または Uninstall）。
    public enum Kind: String, Codable, Sendable {
        case upgrade
        case uninstall
    }

    /// 履歴一覧で一意とする ID。
    public let id: UUID
    /// 操作を行った日時。
    public let date: Date
    /// 対象のエコシステム。
    public let ecosystem: Ecosystem
    /// Upgrade か Uninstall か。
    public let kind: Kind
    /// 対象パッケージ名。
    public let packageName: String
    /// ログ抜粋などの詳細（任意）。
    public let detail: String?

    /// 新しい操作履歴エントリを作る。
    public init(
        id: UUID = UUID(),
        date: Date = Date(),
        ecosystem: Ecosystem,
        kind: Kind,
        packageName: String,
        detail: String? = nil
    ) {
        self.id = id
        self.date = date
        self.ecosystem = ecosystem
        self.kind = kind
        self.packageName = packageName
        self.detail = detail
    }
}
