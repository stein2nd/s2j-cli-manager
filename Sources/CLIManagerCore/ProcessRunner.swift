import Foundation

public struct ProcessResult: Sendable, Equatable {
    public let exitCode: Int32
    public let stdout: String
    public let stderr: String

    public var succeeded: Bool {
        exitCode == 0
    }

    public var combinedLog: String {
        [stdout, stderr].filter { !$0.isEmpty }.joined(separator: "\n")
    }
}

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

    public static func environment(forScriptExecutable scriptPath: String) -> [String: String] {
        let binDir = URL(fileURLWithPath: scriptPath).deletingLastPathComponent().path
        return environment(prependingToPATH: [binDir])
    }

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
