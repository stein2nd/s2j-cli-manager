public struct GlobalPackageRow: Sendable, Equatable, Identifiable {
    public let id: String
    public let name: String
    public let version: String?
    public let ecosystem: Ecosystem
    public let homePath: String?

    public init(
        name: String,
        version: String? = nil,
        ecosystem: Ecosystem,
        homePath: String? = nil
    ) {
        id = name
        self.name = name
        self.version = version
        self.ecosystem = ecosystem
        self.homePath = homePath
    }
}
