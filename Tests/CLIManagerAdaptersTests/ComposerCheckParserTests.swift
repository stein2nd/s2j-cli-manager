@testable import CLIManagerAdapters
import Testing

@Test func parsesAllUpToDateMessageAsEmpty() {
    let sample = "All dependencies match the latest available versions."
    #expect(ComposerCheckParser.parse(sample).isEmpty)
}

@Test func parsesCcuGroupLine() {
    let sample = "  friendsofphp/php-cs-fixer  3.64.0  →  3.95.0"
    let rows = ComposerCheckParser.parse(sample)
    #expect(rows.count == 1)
    #expect(rows[0].name == "friendsofphp/php-cs-fixer")
    #expect(rows[0].current == "3.64.0")
    #expect(rows[0].wanted == "3.95.0")
}

@Test func composerParsesCheckSchemaV1Json() {
    let json = """
    {
      "schemaVersion": 1,
      "command": "check",
      "setupDir": "/Users/me/.config/global-composer",
      "composerHome": "/Users/me/.composer",
      "checkedAt": "2026-12-01T00:00:00.000Z",
      "upToDate": false,
      "packages": [
        {
          "name": "friendsofphp/php-cs-fixer",
          "current": "3.64.0",
          "wanted": "3.95.0",
          "dev": false
        }
      ]
    }
    """
    let rows = ComposerCheckParser.parse(json)
    #expect(rows.count == 1)
    #expect(rows[0].wanted == "3.95.0")
    #expect(ComposerCheckParser.composerHome(fromSchemaV1: json) == "/Users/me/.composer")
}

@Test func parsesCcuJsonOutput() {
    let sample = """
    {
      "monolog/monolog": {
        "constraint": "^3.0",
        "installed": "3.8.0",
        "dev": false,
        "inRange": "3.8.1",
        "latest": null
      }
    }
    """
    let rows = ComposerCheckParser.parse(sample)
    #expect(rows.count == 1)
    #expect(rows[0].name == "monolog/monolog")
    #expect(rows[0].wanted == "3.8.1")
}
