import Foundation

enum PhpExecutableDiscovery {
    /// GUI 起動時は Homebrew 等の `php` / `composer` が PATH に無いことがある。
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
