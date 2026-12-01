public enum Ecosystem: String, Sendable, CaseIterable, Identifiable, Codable {
    case brew
    case npm
    case composer

    public var id: String {
        rawValue
    }

    public var displayName: String {
        switch self {
        case .brew: "Homebrew"
        case .npm: "npm global"
        case .composer: "Composer global"
        }
    }
}
