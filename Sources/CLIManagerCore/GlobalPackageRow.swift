/// ワークスペースの Installed / Outdated 一覧に並べるグローバルパッケージ 1 行分のデータ。
public struct GlobalPackageRow: Sendable, Equatable, Identifiable {
    /// 一覧内で一意とみなす ID（パッケージ名と同じ）。
    public let id: String
    /// パッケージ名。
    public let name: String
    /// インストール済みバージョン（不明なら nil）。
    public let version: String?
    /// 属するエコシステム（npm / Composer など）。
    public let ecosystem: Ecosystem
    /// インストール先パスなどの補足（あれば）。
    public let homePath: String?

    /// 表示用の行データを組み立てる。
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
