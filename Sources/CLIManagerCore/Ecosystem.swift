/// ダッシュボードとワークスペースで扱うパッケージ管理系（Homebrew / npm / Composer）を表す。
public enum Ecosystem: String, Sendable, CaseIterable, Identifiable, Codable {
    case brew
    case npm
    case composer

    /// SwiftUI の `Identifiable` 用に `rawValue` を公開する。
    public var id: String {
        rawValue
    }

    /// UI に表示する人が読める名称を返す。
    public var displayName: String {
        switch self {
        case .brew: "Homebrew"
        case .npm: "npm global"
        case .composer: "Composer global"
        }
    }
}
