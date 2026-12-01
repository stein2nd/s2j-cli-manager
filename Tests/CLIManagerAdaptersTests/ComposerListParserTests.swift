@testable import CLIManagerAdapters
import Testing

@Test func parsesGlobalComposerListHeaderAndRows() {
    let sample = """
    COMPOSER_HOME=/Users/stein/.composer
    Changed current directory to /Users/stein/.composer
    carbonphp/carbon-doctrine-types        3.2.0   Types to use Carbon in Doctrine
    stein2nd/global-composer               1.1.1   Manage globally installed Composer packages
    """
    let rows = ComposerListParser.parse(sample, home: "/fallback")
    #expect(rows.count == 2)
    #expect(rows[0].homePath == "/Users/stein/.composer")
    #expect(rows[0].name == "carbonphp/carbon-doctrine-types")
    #expect(rows[1].name == "stein2nd/global-composer")
}

@Test func composerParsesListSchemaV1Json() {
    let json = """
    {
      "schemaVersion": 1,
      "command": "list",
      "setupDir": "/Users/me/.config/global-composer",
      "composerHome": "/Users/me/.composer",
      "listedAt": "2026-12-01T00:00:00.000Z",
      "packages": [
        { "name": "stein2nd/global-composer", "version": "1.2.0" }
      ]
    }
    """
    let rows = ComposerListParser.parse(json, home: "/fallback")
    #expect(rows.count == 1)
    #expect(rows[0].homePath == "/Users/me/.composer")
    #expect(rows[0].version == "1.2.0")
}
