@testable import CLIManagerAdapters
import Testing

@Test func parsesSimpleListLines() {
    let rows = NpmListParser.parse("eslint 9.0.0\nglobal-npm 1.0.0\n")
    #expect(rows.count == 2)
    #expect(rows[0].name == "eslint")
}

@Test func parsesNvmTreeList() {
    let sample = """
    /Users/stein/.nvm/versions/node/v26.13.1/lib
    ├── @s2j/global-npm@2.3.0
    ├── corepack@0.36.0
    └── wpapi@1.2.2
    """
    let rows = NpmListParser.parse(sample)
    #expect(rows.count == 3)
    #expect(rows[0].name == "@s2j/global-npm")
    #expect(rows[0].version == "2.3.0")
    #expect(rows[2].name == "wpapi")
}

@Test func parsesListSchemaV1Json() {
    let json = """
    {
      "schemaVersion": 1,
      "command": "list",
      "setupDir": "/Users/me/.config/global-npm",
      "globalPrefix": "/Users/me/.nvm/versions/node/v26.13.1/lib",
      "listedAt": "2026-11-30T09:00:00.000Z",
      "packages": [
        { "name": "@s2j/global-npm", "version": "2.4.0", "installPath": null }
      ]
    }
    """
    let rows = NpmListParser.parse(json)
    #expect(rows.count == 1)
    #expect(rows[0].name == "@s2j/global-npm")
    #expect(rows[0].version == "2.4.0")
}
