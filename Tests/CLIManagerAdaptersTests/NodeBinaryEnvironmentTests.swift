@testable import CLIManagerAdapters
import CLIManagerCore
import Foundation
import Testing

@Test func nodeBinaryDirectoriesIncludeHomebrewWhenPresent() {
    let dirs = NodeGlobalNpmDiscovery.nodeBinaryDirectoriesForProcessEnvironment()
    let homebrew = "/opt/homebrew/bin"
    let hasNode = FileManager.default.isExecutableFile(atPath: "\(homebrew)/node")
    if hasNode {
        #expect(dirs.contains(homebrew))
    }
}

@Test func composerProcessEnvironmentPrependsNodeBins() {
    let cli = "/Users/me/.composer/vendor/bin/global-composer"
    var binDirs = [URL(fileURLWithPath: cli).deletingLastPathComponent().path]
    binDirs.append(contentsOf: NodeGlobalNpmDiscovery.nodeBinaryDirectoriesForProcessEnvironment())
    let env = ProcessRunner.environment(prependingToPATH: binDirs)
    #expect(env["PATH"]?.contains(".composer/vendor/bin") == true)
}
