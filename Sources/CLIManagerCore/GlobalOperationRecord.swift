import Foundation

public struct GlobalOperationRecord: Codable, Identifiable, Sendable, Hashable {
    public enum Kind: String, Codable, Sendable {
        case upgrade
        case uninstall
    }

    public let id: UUID
    public let date: Date
    public let ecosystem: Ecosystem
    public let kind: Kind
    public let packageName: String
    public let detail: String?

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
