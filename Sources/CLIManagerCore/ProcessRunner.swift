import Foundation

/// 外部プロセス 1 回分の終了コードと標準出力・標準エラーを保持する。
public struct ProcessResult: Sendable, Equatable {
    /// プロセスの終了コード。
    public let exitCode: Int32
    /// 標準出力の文字列。
    public let stdout: String
    /// 標準エラーの文字列。
    public let stderr: String

    /// 終了コードが 0 なら成功とみなす。
    public var succeeded: Bool {
        exitCode == 0
    }

    /// ログ表示用に stdout と stderr を連結する。
    public var combinedLog: String {
        [stdout, stderr].filter { !$0.isEmpty }.joined(separator: "\n")
    }
}

/// `global-npm` など子プロセスを同期実行し、PATH 解決を行うユーティリティ。
public enum ProcessRunner {
    /// GUI 起動時は nvm 等の Node `bin` が PATH に無いことがある。`global-npm` の shebang (`env node`) 用に先頭へ足す。
    public static func environment(prependingToPATH directories: [String]) -> [String: String] {
        let binDirs = directories.filter { !$0.isEmpty }
        guard !binDirs.isEmpty else { return ProcessInfo.processInfo.environment }

        var env = ProcessInfo.processInfo.environment
        let fallback = "/usr/bin:/bin:/usr/sbin:/sbin"
        let existing = env["PATH"] ?? fallback
        let prefix = binDirs.joined(separator: ":")
        env["PATH"] = "\(prefix):\(existing)"
        return env
    }

    /// ラッパースクリプトのあるディレクトリを PATH の先頭に足した環境変数を作る。
    public static func environment(forScriptExecutable scriptPath: String) -> [String: String] {
        let binDir = URL(fileURLWithPath: scriptPath).deletingLastPathComponent().path
        return environment(prependingToPATH: [binDir])
    }

    /// 指定コマンドを実行して結果をまとめて返す。
    public static func run(
        executable: String,
        arguments: [String] = [],
        environment: [String: String] = [:],
        workingDirectory: URL? = nil
    ) async throws -> ProcessResult {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: executable)
        process.arguments = arguments
        process.environment = ProcessInfo.processInfo.environment.merging(environment) { _, new in new }
        if let workingDirectory {
            process.currentDirectoryURL = workingDirectory
        }

        let outPipe = Pipe()
        let errPipe = Pipe()
        process.standardOutput = outPipe
        process.standardError = errPipe

        try process.run()
        process.waitUntilExit()

        let outData = outPipe.fileHandleForReading.readDataToEndOfFile()
        let errData = errPipe.fileHandleForReading.readDataToEndOfFile()
        let stdout = String(bytes: outData, encoding: .utf8) ?? ""
        let stderr = String(bytes: errData, encoding: .utf8) ?? ""

        return ProcessResult(exitCode: process.terminationStatus, stdout: stdout, stderr: stderr)
    }

    /// `which` で実行ファイルの絶対パスを探す。
    public static func resolveExecutable(_ name: String) -> String? {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/which")
        process.arguments = [name]
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = Pipe()
        do {
            try process.run()
            process.waitUntilExit()
            guard process.terminationStatus == 0 else { return nil }
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            let path = (String(bytes: data, encoding: .utf8) ?? "")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            return path.isEmpty ? nil : path
        } catch {
            return nil
        }
    }
}
