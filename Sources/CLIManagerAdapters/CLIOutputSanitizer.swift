import CLIManagerCore
import Foundation

enum CLIOutputSanitizer {
    private static let ansiPattern = try? NSRegularExpression(pattern: #"\u{1B}\[[0-9;]*m"#)

    static func stripAnsi(_ text: String) -> String {
        guard let ansiPattern else { return text }
        let range = NSRange(text.startIndex..., in: text)
        return ansiPattern.stringByReplacingMatches(in: text, range: range, withTemplate: "")
    }

    static func combinedOutput(_ result: ProcessResult) -> String {
        [result.stdout, result.stderr].filter { !$0.isEmpty }.joined(separator: "\n")
    }
}
