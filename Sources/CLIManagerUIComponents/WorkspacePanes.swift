import AppKit
import CLIManagerAdapters
import CLIManagerCore
import SwiftUI

// MARK: - Installed / Outdated

struct WorkspaceInstalledOutdatedPane: View {
    let context: WorkspaceContext
    let section: CLIManagerWorkspaceSection

    @Environment(\.workspaceSearchText) private var searchText
    @State private var confirmUpgradePackage: String?
    @State private var confirmUninstallPackage: String?

    private var model: AppModel {
        context.model
    }

    var body: some View {
        packageList
            .confirmationDialog(
                upgradeConfirmationTitle,
                isPresented: Binding(
                    get: { confirmUpgradePackage != nil },
                    set: {
                        if !$0 {
                            confirmUpgradePackage = nil
                        }
                    }
                )
            ) {
                Button(CLIManagerL10n.upgrade) {
                    let name = confirmUpgradePackage
                    confirmUpgradePackage = nil
                    Task {
                        if let name {
                            await model.upgradePackage(name)
                        }
                    }
                }
                Button(CLIManagerL10n.cancel, role: .cancel) { confirmUpgradePackage = nil }
            }
            .confirmationDialog(
                CLIManagerL10n.confirmUninstall,
                isPresented: Binding(
                    get: { confirmUninstallPackage != nil },
                    set: {
                        if !$0 {
                            confirmUninstallPackage = nil
                        }
                    }
                )
            ) {
                Button(CLIManagerL10n.uninstall, role: .destructive) {
                    let name = confirmUninstallPackage
                    confirmUninstallPackage = nil
                    Task {
                        if let name {
                            await model.uninstallPackage(name)
                        }
                    }
                }
                Button(CLIManagerL10n.cancel, role: .cancel) { confirmUninstallPackage = nil }
            }
    }

    private var listPackages: [GlobalPackageRow] {
        let base: [GlobalPackageRow] = switch section {
        case .installed: context.packages
        case .outdated: context.packages.filter { context.outdatedPackageNames.contains($0.name) }
        default: []
        }
        return base.filter { PackageNameFilter.matches($0.name, query: searchText.wrappedValue) }
    }

    private var upgradeConfirmationTitle: String {
        switch context.ecosystem {
        case .npm, .composer: CLIManagerL10n.confirmUpgradePackage
        case .brew: CLIManagerL10n.confirmUpgradeGeneric
        }
    }

    @ViewBuilder
    private var packageList: some View {
        if listPackages.isEmpty {
            let hasQuery = !searchText.wrappedValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            let message = hasQuery
                ? CLIManagerL10n.installedSearchEmpty
                : (section == .outdated ? CLIManagerL10n.outdatedEmpty : CLIManagerL10n.installedSearchEmpty)
            Text(message)
                .foregroundStyle(.secondary)
                .padding()
                .frame(maxWidth: .infinity, alignment: .topLeading)
        } else {
            List(listPackages) { pkg in
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        packageTitleRow(for: pkg)
                        packageVersionSubtitle(for: pkg)
                    }
                    Spacer()
                    packageActions(for: pkg)
                }
                .padding(.vertical, 4)
            }
        }
    }

    private func packageTitleRow(for pkg: GlobalPackageRow) -> some View {
        HStack(spacing: 6) {
            Text(pkg.name).font(.headline)
            if context.outdatedPackageNames.contains(pkg.name) {
                Text(CLIManagerL10n.packageUpdateAvailable)
                    .font(.caption)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.orange.opacity(0.2))
                    .foregroundStyle(.orange)
                    .clipShape(RoundedRectangle(cornerRadius: 4))
            }
        }
    }

    @ViewBuilder
    private func packageVersionSubtitle(for pkg: GlobalPackageRow) -> some View {
        if let entry = context.outdatedPackage(named: pkg.name),
           context.outdatedPackageNames.contains(pkg.name),
           let wanted = entry.wanted
        {
            let installed = entry.current ?? pkg.version ?? "?"
            Text(CLIManagerL10n.versionArrow(installed, wanted))
                .font(.caption)
                .foregroundStyle(.secondary)
        } else if let version = pkg.version {
            Text(version).font(.caption).foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private func packageActions(for pkg: GlobalPackageRow) -> some View {
        let outdated = context.outdatedPackageNames.contains(pkg.name)
        let disabled = context.selectedSetupProfile?.isAvailable == false
        HStack(spacing: 8) {
            if outdated {
                Button(CLIManagerL10n.upgrade) { confirmUpgradePackage = pkg.name }
                    .buttonStyle(.borderedProminent)
                    .disabled(disabled)
            }
            Button(CLIManagerL10n.uninstall) { confirmUninstallPackage = pkg.name }
                .buttonStyle(.bordered)
                .disabled(disabled)
        }
    }
}

// MARK: - Security

struct WorkspaceSecurityPane: View {
    let context: WorkspaceContext

    private var model: AppModel {
        context.model
    }

    var body: some View {
        VStack {
            Button(CLIManagerL10n.loadAuditJSON) { Task { await model.loadSecurityDetail() } }
                .disabled(model.selectedSetupProfile?.isAvailable == false)
                .padding(.top)
            if model.securityJSON.isEmpty {
                Text(CLIManagerL10n.securityEmpty).foregroundStyle(.secondary)
            } else {
                GroupBox(CLIManagerL10n.auditJSONGroup) {
                    ScrollView {
                        Text(model.securityJSON).font(.system(.caption, design: .monospaced))
                    }
                    .frame(minHeight: 160)
                }
                .padding()
            }
        }
    }
}

// MARK: - Warnings

struct WorkspaceWarningsPane: View {
    let context: WorkspaceContext

    private var model: AppModel {
        context.model
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                let lines = model.workspaceWarningLines
                if lines.isEmpty {
                    Text(CLIManagerL10n.warningsEmpty)
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(lines, id: \.self) { line in
                        Text(line)
                            .textSelection(.enabled)
                    }
                }
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .topLeading)
        }
    }
}

// MARK: - History

struct WorkspaceHistoryPane: View {
    let context: WorkspaceContext

    @Environment(\.workspaceSearchText) private var searchText

    private var model: AppModel {
        context.model
    }

    private static let historyDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter
    }()

    var body: some View {
        let records = model.operationHistoryForWorkspace.filter {
            PackageNameFilter.matches($0.packageName, query: searchText.wrappedValue)
        }
        if records.isEmpty {
            VStack(spacing: 16) {
                Image(systemName: "clock.arrow.circlepath")
                    .font(.system(size: 48))
                    .foregroundStyle(.secondary)
                Text(CLIManagerL10n.historyEmpty)
                    .font(.headline)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .topLeading)
            .padding()
        } else {
            List(records) { record in
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(record.packageName).font(.headline)
                        Text(Self.historyDateFormatter.string(from: record.date))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Text(record.kind.historyLabel).font(.caption).foregroundStyle(.secondary)
                }
                .padding(.vertical, 4)
            }
        }
    }
}

// MARK: - Environment

struct WorkspaceEnvironmentPane: View {
    let context: WorkspaceContext

    private var model: AppModel {
        context.model
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if context.ecosystem == .npm, let snap = model.npmEnvironmentSnapshot {
                    environmentBlock(title: CLIManagerL10n.envDetection, lines: npmDetectionLines(snap))
                    if let versionBlock = npmVersionBlock(snap) {
                        monospaceBlock(title: CLIManagerL10n.envVersion, text: versionBlock)
                    }
                    if let config = snap.globalNpmConfigOutput, !config.isEmpty {
                        monospaceBlock(title: CLIManagerL10n.envConfig, text: config)
                    }
                    environmentBlock(title: CLIManagerL10n.envPaths, lines: npmPathLines(snap))
                    environmentBlock(title: CLIManagerL10n.envCLIData, lines: npmDataLines(snap))
                    environmentBlock(
                        title: CLIManagerL10n.envShortcuts,
                        content: shortcutsBlock(
                            command: "global-npm config",
                            label: CLIManagerL10n.envOpenTerminalConfig
                        )
                    )
                } else if context.ecosystem == .composer, let snap = model.composerEnvironmentSnapshot {
                    environmentBlock(title: CLIManagerL10n.envDetection, lines: composerDetectionLines(snap))
                    if let versionBlock = composerVersionBlock(snap) {
                        monospaceBlock(title: CLIManagerL10n.envVersion, text: versionBlock)
                    }
                    if let config = snap.globalComposerConfigOutput, !config.isEmpty {
                        monospaceBlock(title: CLIManagerL10n.envConfig, text: config)
                    }
                    environmentBlock(title: CLIManagerL10n.envPaths, lines: composerPathLines(snap))
                    environmentBlock(title: CLIManagerL10n.envCLIData, lines: composerDataLines(snap))
                    environmentBlock(
                        title: CLIManagerL10n.envShortcuts,
                        content: shortcutsBlock(
                            command: "global-composer config",
                            label: CLIManagerL10n.envOpenTerminalConfigComposer
                        )
                    )
                } else {
                    Text(CLIManagerL10n.environmentLoading)
                        .foregroundStyle(.secondary)
                }
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .topLeading)
        }
        .task { await model.loadEnvironmentSnapshot() }
    }

    private func npmDetectionLines(_ snap: NpmEnvironmentSnapshot) -> [String] {
        var lines: [String] = []
        if let path = snap.globalNpmPath {
            lines.append(path)
        }
        if let node = snap.nodePath {
            lines.append("node: \(node)")
        }
        if let arch = snap.architectureLabel {
            lines.append("\(CLIManagerL10n.envArchitecture): \(arch)")
        }
        return lines.isEmpty ? [CLIManagerL10n.emDash] : lines
    }

    private func npmVersionBlock(_ snap: NpmEnvironmentSnapshot) -> String? {
        var lines: [String] = []
        if let nodeVersion = trimmedCLIVersion(snap.nodeVersion) {
            lines.append("Node.js \(nodeVersion)")
        }
        if let npmVersion = trimmedCLIVersion(snap.npmVersion) {
            lines.append("npm \(npmVersion)")
        }
        if let globalVersion = trimmedCLIVersion(snap.globalNpmVersion) {
            lines.append("global-npm \(globalVersion)")
        }
        return lines.isEmpty ? nil : lines.joined(separator: "\n")
    }

    private func npmPathLines(_ snap: NpmEnvironmentSnapshot) -> [String] {
        var lines: [String] = []
        if let dir = snap.setupDirPath {
            lines.append("GLOBAL_NPM_SETUP_DIR: \(dir)")
        }
        if let prefix = snap.npmPrefix?.trimmingCharacters(in: .whitespacesAndNewlines), !prefix.isEmpty {
            lines.append("npm prefix -g: \(prefix)")
        }
        return lines.isEmpty ? [CLIManagerL10n.emDash] : lines
    }

    private func npmDataLines(_ snap: NpmEnvironmentSnapshot) -> [String] {
        [
            snap.operationHistoryPath,
            snap.appSupportPath,
        ]
    }

    private func composerDetectionLines(_ snap: ComposerEnvironmentSnapshot) -> [String] {
        var lines: [String] = []
        if let path = snap.globalComposerPath {
            lines.append(path)
        }
        if let php = snap.phpPath {
            lines.append("php: \(php)")
        }
        if let composer = snap.composerPath {
            lines.append("composer: \(composer)")
        }
        if let arch = snap.architectureLabel {
            lines.append("\(CLIManagerL10n.envArchitecture): \(arch)")
        }
        return lines.isEmpty ? [CLIManagerL10n.emDash] : lines
    }

    private func composerVersionBlock(_ snap: ComposerEnvironmentSnapshot) -> String? {
        var lines: [String] = []
        if let phpVersion = trimmedCLIVersion(snap.phpVersion) {
            lines.append(phpVersion)
        }
        if let composerVersion = trimmedCLIVersion(snap.composerVersion) {
            lines.append("Composer \(composerVersion)")
        }
        if let globalVersion = trimmedCLIVersion(snap.globalComposerVersion) {
            lines.append("global-composer \(globalVersion)")
        }
        return lines.isEmpty ? nil : lines.joined(separator: "\n")
    }

    private func trimmedCLIVersion(_ raw: String?) -> String? {
        guard let raw else { return nil }
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    private func composerPathLines(_ snap: ComposerEnvironmentSnapshot) -> [String] {
        var lines: [String] = []
        if let dir = snap.setupDirPath {
            lines.append("GLOBAL_COMPOSER_SETUP_DIR: \(dir)")
        }
        lines.append("COMPOSER_HOME: \(snap.composerHomePath)")
        return lines
    }

    private func composerDataLines(_ snap: ComposerEnvironmentSnapshot) -> [String] {
        [
            snap.operationHistoryPath,
            snap.appSupportPath,
        ]
    }

    private func shortcutsBlock(command: String, label: String) -> some View {
        Button(label) {
            BrewTerminalLauncher.copyAndRunInTerminal(command: command)
        }
    }

    private func monospaceBlock(title: String, text: String) -> some View {
        GroupBox(title) {
            Text(text)
                .font(.system(.caption, design: .monospaced))
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func environmentBlock(title: String, lines: [String]) -> some View {
        GroupBox(title) {
            VStack(alignment: .leading, spacing: 4) {
                ForEach(lines, id: \.self) { line in
                    Text(line).font(.caption).textSelection(.enabled)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func environmentBlock(title: String, content: some View) -> some View {
        GroupBox(title) { content.frame(maxWidth: .infinity, alignment: .leading) }
    }
}

// MARK: - Catalog

struct WorkspaceCatalogPane: View {
    let context: WorkspaceContext

    @Environment(\.workspaceSearchText) private var searchText
    @State private var catalogRange: CatalogPageRange = .aThroughE

    private var model: AppModel {
        context.model
    }

    var body: some View {
        Group {
            switch context.ecosystem {
            case .npm:
                npmCatalogBody
            case .composer:
                composerCatalogBody
            case .brew:
                EmptyView()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var npmCatalogBody: some View {
        VStack(alignment: .leading, spacing: 0) {
            ScrollView {
                WorkspaceNpmCatalogSearchForm(
                    query: Binding(
                        get: { model.npmCatalogSearchQuery },
                        set: { model.npmCatalogSearchQuery = $0 }
                    )
                ) {
                    Task { await model.runNpmCatalogRegistrySearch() }
                }
            }
            .frame(minHeight: 120, maxHeight: 360)
            .clipped()
            Divider()
            catalogResultsList(
                packages: model.npmCatalogPackages,
                isLoading: model.npmCatalogIsLoading,
                error: model.npmCatalogError,
                emptyMessage: CLIManagerL10n.catalogNpmSearchPrompt
            )
            Text(CLIManagerL10n.catalogNpmApiNote)
                .font(.caption2)
                .foregroundStyle(.tertiary)
                .padding(8)
        }
    }

    private var composerCatalogBody: some View {
        VStack(alignment: .leading, spacing: 0) {
            if searchText.wrappedValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                CatalogPageRangeBar(selection: $catalogRange) { model.composerCatalogCount(for: $0) }
                Divider()
            }
            catalogResultsList(
                packages: filteredComposerPackages,
                isLoading: model.composerCatalogIsLoading,
                error: model.composerCatalogError,
                emptyMessage: CLIManagerL10n.catalogEmpty
            )
            Text(CLIManagerL10n.catalogPackagistApiNote)
                .font(.caption2)
                .foregroundStyle(.tertiary)
                .padding(8)
        }
        .task { await model.refreshComposerCatalogIfNeeded() }
    }

    private var filteredComposerPackages: [NpmCatalogPackage] {
        let queryTrimmed = searchText.wrappedValue.trimmingCharacters(in: .whitespacesAndNewlines)
        let ranged = model.composerCatalogPackages.filter { pkg in
            if queryTrimmed.isEmpty {
                return catalogRange.matches(packageName: pkg.name)
            }
            return PackageNameFilter.matches(pkg.name, query: searchText.wrappedValue)
        }
        return ranged.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    private func filteredNpmPackages(_ packages: [NpmCatalogPackage]) -> [NpmCatalogPackage] {
        let sorted = packages.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        let queryTrimmed = searchText.wrappedValue.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !queryTrimmed.isEmpty else { return sorted }
        return sorted.filter { PackageNameFilter.matches($0.name, query: searchText.wrappedValue) }
    }

    @ViewBuilder
    private func catalogResultsList(
        packages: [NpmCatalogPackage],
        isLoading: Bool,
        error: String?,
        emptyMessage: String
    ) -> some View {
        let filtered = context.ecosystem == .npm ? filteredNpmPackages(packages) : packages
        let displayed = Array(filtered.prefix(CatalogDisplayLimits.listRowCap))

        if isLoading, packages.isEmpty {
            ProgressView(CLIManagerL10n.catalogLoading)
                .padding()
        } else if let error {
            Text(error).foregroundStyle(.red).padding()
        } else if filtered.isEmpty {
            Text(emptyMessage)
                .foregroundStyle(.secondary)
                .padding()
        } else {
            List(displayed) { pkg in
                VStack(alignment: .leading, spacing: 4) {
                    Text(pkg.name).font(.headline)
                    if let version = pkg.version {
                        Text(version).font(.caption).foregroundStyle(.secondary)
                    }
                    if let description = pkg.description {
                        Text(description).font(.caption).lineLimit(2)
                    }
                }
                .padding(.vertical, 2)
            }
        }
        if filtered.count > CatalogDisplayLimits.listRowCap {
            Text(CLIManagerL10n.catalogDisplayCapped(filtered.count, CatalogDisplayLimits.listRowCap))
                .font(.caption2)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 8)
        }
    }
}
