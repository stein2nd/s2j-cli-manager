import CLIManagerCore
import Foundation

/// プロセス出力から ANSI エスケープを取り除き、標準出力と標準エラーを結合する。
enum CLIOutputSanitizer {
    private static let ansiPattern = try? NSRegularExpression(pattern: #"\u{1B}\[[0-9;]*m"#)

    /// 文字列から ANSI の色・スタイル制御シーケンスを除去する。
    static func stripAnsi(_ text: String) -> String {
        guard let ansiPattern else { return text }
        let range = NSRange(text.startIndex..., in: text)
        return ansiPattern.stringByReplacingMatches(in: text, range: range, withTemplate: "")
    }

    /// プロセス結果の標準出力と標準エラーを改行で連結する。
    static func combinedOutput(_ result: ProcessResult) -> String {
        [result.stdout, result.stderr].filter { !$0.isEmpty }.joined(separator: "\n")
    }
}
