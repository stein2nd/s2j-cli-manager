@testable import CLIManagerAdapters
import Testing

@Test func nodeRuntimeLabelForNvmPath() {
    let path = "/Users/me/.nvm/versions/node/v26.13.1/bin/global-npm"
    #expect(NodeGlobalNpmDiscovery.nodeRuntimeLabel(from: path) == "nvm · Node v26.13.1")
}

@Test func nodeRuntimeLabelForFnmPath() {
    let path = "/Users/me/.local/share/fnm/node-versions/v22.0.0/installation/bin/global-npm"
    #expect(NodeGlobalNpmDiscovery.nodeRuntimeLabel(from: path) == "fnm · Node v22.0.0")
}

@Test func nodeRuntimeLabelForMisePath() {
    let path = "/Users/me/.local/share/mise/installs/node/20.10.0/bin/global-npm"
    #expect(NodeGlobalNpmDiscovery.nodeRuntimeLabel(from: path) == "mise · Node 20.10.0")
}

@Test func nodeRuntimeLabelForVoltaPath() {
    let path = "/Users/me/.volta/tools/image/node/18.20.4/bin/global-npm"
    #expect(NodeGlobalNpmDiscovery.nodeRuntimeLabel(from: path) == "Volta · Node 18.20.4")
}

@Test func nodeRuntimeLabelForAsdfPath() {
    let path = "/Users/me/.asdf/installs/nodejs/16.20.2/bin/global-npm"
    #expect(NodeGlobalNpmDiscovery.nodeRuntimeLabel(from: path) == "asdf · Node 16.20.2")
}

@Test func nodeRuntimeLabelForNPath() {
    let path = "/usr/local/n/versions/node/21.7.3/bin/global-npm"
    #expect(NodeGlobalNpmDiscovery.nodeRuntimeLabel(from: path) == "n · Node 21.7.3")
}
