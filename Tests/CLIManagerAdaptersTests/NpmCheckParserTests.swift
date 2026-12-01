@testable import CLIManagerAdapters
import Testing

@Test func parsesNcuGlobalCheckLinesOnly() {
    let sample = """


     textlint  16.1.3  →  16.1.4    6 hours ago

    ncu itself cannot upgrade global packages. Run the following to upgrade all global packages:

    npm -g install textlint@16.1.4

    """
    let rows = NpmCheckParser.parse(sample)
    #expect(rows.count == 1)
    #expect(rows[0].name == "textlint")
    #expect(rows[0].current == "16.1.3")
    #expect(rows[0].wanted == "16.1.4")
}

@Test func scopedPackageNameOnCheckLine() {
    let line = "@s2j/global-npm  2.3.0  →  2.4.0    1 day ago"
    let row = NpmCheckParser.parseLine(line)
    #expect(row?.name == "@s2j/global-npm")
    #expect(row?.wanted == "2.4.0")
}

@Test func parsesCheckSchemaV1Json() {
    let json = """
    {
      "schemaVersion": 1,
      "command": "check",
      "setupDir": "/Users/me/.config/global-npm",
      "checkedAt": "2026-11-30T09:00:00.000Z",
      "upToDate": false,
      "packages": [
        {
          "name": "textlint",
          "current": "16.1.3",
          "wanted": "16.1.4",
          "installSpec": "textlint@16.1.4"
        }
      ]
    }
    """
    let rows = NpmCheckParser.parse(json)
    #expect(rows.count == 1)
    #expect(rows[0].name == "textlint")
    #expect(rows[0].wanted == "16.1.4")
}

@Test func upToDateCheckJsonIsEmpty() {
    let json = #"{"schemaVersion":1,"command":"check","packages":[],"upToDate":true}"#
    let rows = NpmCheckParser.parse(json)
    #expect(rows.isEmpty)
}
