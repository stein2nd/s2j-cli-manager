import Foundation

/// CLI 実行・出力解析で発生しうるエラーをアプリ向けの文言にまとめる。
public enum CLIManagerError: Error, Sendable, LocalizedError {
    case commandNotFound(String)
    case processFailed(command: String, exitCode: Int32, log: String)
    case parseFailed(command: String, log: String)

    /// ユーザー向けの短い説明文を返す。
    public var errorDescription: String? {
        switch self {
        case let .commandNotFound(name):
            "\(name) が PATH に見つかりません"
        case let .processFailed(command, exitCode, _):
            "\(command) が終了コード \(exitCode) で失敗しました"
        case let .parseFailed(command, _):
            "\(command) の出力を解釈できません"
        }
    }
}
