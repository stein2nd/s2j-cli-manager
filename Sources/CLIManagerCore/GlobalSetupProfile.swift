import Foundation

/// 検出した Global npm Setup / Global composer Setup など、実行に使うセットアップ一式の説明。
public struct GlobalSetupProfile: Sendable, Identifiable, Equatable, Hashable {
    /// ピッカー選択用の一意 ID。
    public let id: String
    /// ユーザーに見せるタイトル。
    public let title: String
    /// 補足説明（任意）。
    public let subtitle: String?
    /// `global-npm` / `global-composer` など CLI の絶対パス（未検出なら nil）。
    public let globalCLIPath: String?
    /// セットアップ用マニフェストがあるディレクトリ（任意）。
    public let setupDir: URL?
    /// このプロファイルでコマンドを実行できるか。
    public let isAvailable: Bool

    /// セットアッププロファイルの属性をまとめて保持する。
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
