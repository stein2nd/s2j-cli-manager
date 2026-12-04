import Foundation

/// GUI 起動時に不足しがちな PHP / Composer 用バイナリディレクトリを探索する。
enum PhpExecutableDiscovery {
    /// 実行可能な php または composer が存在する bin ディレクトリを優先順で返す。
    static func binDirectoriesForProcessEnvironment() -> [String] {
        var ordered: [String] = []
        for dir in ["/opt/homebrew/bin", "/opt/homebrew/opt/php/bin", "/usr/local/bin"] {
            let php = URL(fileURLWithPath: dir).appendingPathComponent("php", isDirectory: false).path
            let composer = URL(fileURLWithPath: dir).appendingPathComponent("composer", isDirectory: false).path
            if FileManager.default.isExecutableFile(atPath: php)
                || FileManager.default.isExecutableFile(atPath: composer)
            {
                ordered.append(dir)
            }
        }
        return ordered
    }
}
