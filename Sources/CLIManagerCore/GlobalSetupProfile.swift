import Foundation

public struct GlobalSetupProfile: Sendable, Identifiable, Equatable, Hashable {
    public let id: String
    public let title: String
    public let subtitle: String?
    public let globalCLIPath: String?
    public let setupDir: URL?
    public let isAvailable: Bool

    public init(
        id: String,
        title: String,
        subtitle: String? = nil,
        globalCLIPath: String? = nil,
        setupDir: URL? = nil,
        isAvailable: Bool = true
    ) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.globalCLIPath = globalCLIPath
        self.setupDir = setupDir
        self.isAvailable = isAvailable
    }
}
