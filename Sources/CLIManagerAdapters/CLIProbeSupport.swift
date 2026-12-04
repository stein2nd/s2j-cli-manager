import Darwin
import Foundation

enum CLIProbeSupport {
    static func which(_ name: String) -> String? {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/which")
        process.arguments = [name]
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = FileHandle.nullDevice
        do {
            try process.run()
            process.waitUntilExit()
            guard process.terminationStatus == 0 else { return nil }
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            let path = String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines)
            return path?.isEmpty == false ? path : nil
        } catch {
            return nil
        }
    }

    static func environmentWithPrependedPath(binDirectory: String?) -> [String: String] {
        var env = ProcessInfo.processInfo.environment
        guard let binDirectory, !binDirectory.isEmpty else { return env }
        let existing = env["PATH"] ?? ""
        env["PATH"] = existing.isEmpty ? binDirectory : "\(binDirectory):\(existing)"
        return env
    }

    static func runCapturing(
        executable: String?,
        args: [String],
        environment: [String: String]? = nil
    ) async -> String? {
        guard let executable, FileManager.default.isExecutableFile(atPath: executable) else { return nil }
        return await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .utility).async {
                let process = Process()
                process.executableURL = URL(fileURLWithPath: executable)
                process.arguments = args
                process.environment = environment ?? ProcessInfo.processInfo.environment
                let pipe = Pipe()
                process.standardOutput = pipe
                process.standardError = pipe
                do {
                    try process.run()
                    process.waitUntilExit()
                    let data = pipe.fileHandleForReading.readDataToEndOfFile()
                    let text = String(data: data, encoding: .utf8)
                    continuation.resume(returning: text)
                } catch {
                    continuation.resume(returning: nil)
                }
            }
        }
    }

    static func runVersion(
        executable: String?,
        args: [String],
        environment: [String: String]? = nil
    ) async -> String? {
        guard let executable else { return nil }
        let raw = await runCapturing(executable: executable, args: args, environment: environment)
        return raw?.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func architectureLabel() -> String? {
        var sysinfo = utsname()
        uname(&sysinfo)
        let machine = withUnsafePointer(to: &sysinfo.machine) {
            $0.withMemoryRebound(to: CChar.self, capacity: 1) {
                String(validatingCString: $0)
            }
        }
        guard let machine else { return nil }
        switch machine {
        case "arm64": return "Apple Silicon (arm64)"
        case "x86_64": return "Intel (x86_64)"
        default: return machine
        }
    }
}
