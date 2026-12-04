import CLIManagerAdapters
import SwiftUI

/// npm Catalog — `/-/v1/search` qualifier 入力。
struct WorkspaceNpmCatalogSearchForm: View {
    @Binding var query: NpmRegistrySearchQuery
    var onSearch: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(CLIManagerL10n.catalogNpmSearchIntro)
                .font(.caption)
                .foregroundStyle(.secondary)

            qualifierRow(
                title: CLIManagerL10n.catalogNpmAuthor,
                text: $query.author,
                help: CLIManagerL10n.catalogNpmAuthorHelp
            )
            qualifierRow(
                title: CLIManagerL10n.catalogNpmMaintainer,
                text: $query.maintainer,
                help: CLIManagerL10n.catalogNpmMaintainerHelp
            )
            qualifierRow(
                title: CLIManagerL10n.catalogNpmScope,
                text: $query.scope,
                help: CLIManagerL10n.catalogNpmScopeHelp
            )

            VStack(alignment: .leading, spacing: 4) {
                Text(CLIManagerL10n.catalogNpmKeywords)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                TextField(CLIManagerL10n.catalogNpmKeywordsPlaceholder, text: $query.keywords)
                    .textFieldStyle(.roundedBorder)
                Picker(CLIManagerL10n.catalogNpmKeywordsCombine, selection: $query.keywordsCombine) {
                    Text(CLIManagerL10n.catalogNpmKeywordsOr).tag(NpmRegistrySearchQuery.KeywordsCombine.keywordOr)
                    Text(CLIManagerL10n.catalogNpmKeywordsAnd).tag(NpmRegistrySearchQuery.KeywordsCombine.keywordAnd)
                }
                .pickerStyle(.segmented)
                Text(CLIManagerL10n.catalogNpmKeywordsHelp)
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text(CLIManagerL10n.catalogNpmFilters)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Toggle("not:unstable", isOn: $query.notUnstable)
                Toggle("is:unstable", isOn: $query.isUnstable)
                Toggle("not:insecure", isOn: $query.notInsecure)
                Toggle("is:insecure", isOn: $query.isInsecure)
                Toggle("boost-exact:false", isOn: $query.boostExactFalse)
            }
            .toggleStyle(.checkbox)

            qualifierRow(
                title: CLIManagerL10n.catalogNpmFreeText,
                text: $query.freeText,
                help: CLIManagerL10n.catalogNpmFreeTextHelp
            )

            if let preview = query.assembledSearchText() {
                VStack(alignment: .leading, spacing: 4) {
                    Text(CLIManagerL10n.catalogNpmQueryPreview)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(preview)
                        .font(.system(.caption, design: .monospaced))
                        .textSelection(.enabled)
                        .padding(6)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color(nsColor: .controlBackgroundColor))
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                }
            }

            Button(CLIManagerL10n.catalogNpmSearchRun) {
                onSearch()
            }
            .keyboardShortcut(.return, modifiers: [.command])
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
    }

    private func qualifierRow(title: String, text: Binding<String>, help: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            TextField(title, text: text)
                .textFieldStyle(.roundedBorder)
            Text(help)
                .font(.caption2)
                .foregroundStyle(.tertiary)
        }
    }
}
