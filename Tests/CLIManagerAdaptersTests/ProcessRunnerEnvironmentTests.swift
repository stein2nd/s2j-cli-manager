@testable import CLIManagerCore
import Testing

@Test func prependsBinDirectoryToPATH() {
    let env = ProcessRunner.environment(prependingToPATH: ["/opt/node/bin"])
    #expect(env["PATH"]?.hasPrefix("/opt/node/bin:") == true)
}

@Test func scriptExecutableUsesParentBinOnPATH() {
    let env = ProcessRunner.environment(forScriptExecutable: "/Users/me/.nvm/versions/node/v26.13.1/bin/global-npm")
    #expect(env["PATH"]?.contains("/Users/me/.nvm/versions/node/v26.13.1/bin") == true)
}
