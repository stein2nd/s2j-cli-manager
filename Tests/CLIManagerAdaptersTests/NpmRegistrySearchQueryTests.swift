import CLIManagerAdapters
import Testing

@Test func npmSearchQueryAssemblesQualifiers() {
    var query = NpmRegistrySearchQuery()
    query.author = "bcoe"
    query.keywords = "cli, mcp"
    query.keywordsCombine = .keywordOr
    query.notUnstable = true
    query.freeText = "express"
    let text = query.assembledSearchText()
    #expect(text == "author:bcoe keywords:cli,mcp not:unstable express")
}

@Test func npmSearchQueryKeywordsAndMode() {
    var query = NpmRegistrySearchQuery()
    query.keywords = "cli typescript"
    query.keywordsCombine = .keywordAnd
    let text = query.assembledSearchText()
    #expect(text == "keywords:cli+typescript")
}
