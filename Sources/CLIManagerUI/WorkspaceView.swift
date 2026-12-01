import AppKit
import CLIManagerCore
import SwiftUI

public struct WorkspaceView: View {
    @Bindable var model: AppModel
    @State private var confirmUpgradePackage: String?
    @State private var confirmUninstallPackage: String?
    @StateObject private var sourceListAdapter = CLIManagerSourceListAdapter()
    @State private var workspaceSection: CLIManagerWorkspaceSection = .installed

    public init(model: AppModel) {
        self.model = model
    }

    public var body: some View {
        NavigationSplitView {
            CLIManagerSourceListSidebar(adapter: sourceListAdapter, model: model, section: $workspaceSection)
        } detail: {
            workspaceDetail
        }
        .navigationTitle(model.selectedEcosystem.displayName)
        .task(id: model.selectedEcosystem) {
            model.beginWorkspaceRefresh()
            model.reloadSetupProfiles()
            await model.refreshWorkspace()
        }
        .onChange(of: model.selectedSetupProfileId) {
            model.applySelectedSetupProfileFromPicker()
            Task { await model.refreshWorkspace() }
        }
    }

    private var workspaceDetail: some View {
        VStack(alignment: .leading, spacing: 0) {
            setupProfilePicker
                .padding()

            if model.selectedEcosystem == .composer, model.composerNeedsInstall {
                Text("COMPOSER_HOME に composer.json がありません。ターミナルで `global-composer install` を実行してください。")
                    .foregroundStyle(.orange)
                    .padding(.horizontal)
            }

            if model.selectedSetupProfile?.isAvailable == false {
                Text("選択したセットアップツールは利用できません。PATH とセットアップ手順を確認してください。")
                    .foregroundStyle(.orange)
                    .padding(.horizontal)
            }

            switch workspaceSection {
            case .installed, .outdated:
                packageList
            case .security:
                securityPane
            case .warnings:
                warningsPane
            case .history:
                operationHistoryPane
            case .catalog:
                placeholderPane("Catalog — パッケージ探索は将来リリース予定です。")
            }

            GroupBox {
                ScrollView {
                    Text(model.logText.isEmpty ? "—" : model.logText)
                        .font(.system(.body, design: .monospaced))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .textSelection(.enabled)
                }
                .frame(height: 120)
            } label: {
                HStack {
                    Text("ログ")
                    Spacer()
                    Button("コピー") {
                        copyWorkspaceLogToPasteboard()
                    }
                    .disabled(model.logText.isEmpty)
                    .help("表示中のログをクリップボードにコピー")
                }
            }
            .padding()

            HStack {
                Button("Refresh") {
                    Task { await model.refreshWorkspace() }
                }
                .disabled(model.selectedSetupProfile?.isAvailable == false)
                Button("確認済み") { model.acknowledgeCurrent() }
            }
            .padding(.bottom)
        }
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
            Button("Upgrade") {
                let name = confirmUpgradePackage
                confirmUpgradePackage = nil
                Task {
                    if let name {
                        await model.upgradePackage(name)
                    }
                }
            }
            Button("キャンセル", role: .cancel) { confirmUpgradePackage = nil }
        }
        .confirmationDialog(
            "グローバルからアンインストールしますか?",
            isPresented: Binding(
                get: { confirmUninstallPackage != nil },
                set: {
                    if !$0 {
                        confirmUninstallPackage = nil
                    }
                }
            )
        ) {
            Button("Uninstall", role: .destructive) {
                let name = confirmUninstallPackage
                confirmUninstallPackage = nil
                Task {
                    if let name {
                        await model.uninstallPackage(name)
                    }
                }
            }
            Button("キャンセル", role: .cancel) { confirmUninstallPackage = nil }
        }
        .overlay {
            if model.isBusy {
                ProgressView().scaleEffect(1.5)
            }
        }
    }

    private var setupProfilePicker: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("セットアップツール")
                .font(.caption)
                .foregroundStyle(.secondary)
            Picker("セットアップツール", selection: $model.selectedSetupProfileId) {
                ForEach(model.setupProfiles) { profile in
                    Text(profile.title)
                        .tag(profile.id)
                }
            }
            .labelsHidden()
            .pickerStyle(.menu)
            if model.selectedEcosystem == .npm, let cli = model.selectedSetupProfile?.globalCLIPath {
                Text("global-npm: \(cli)")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                if let manifest = model.selectedSetupProfile?.setupDir?.path {
                    Text("GLOBAL_NPM_SETUP_DIR: \(manifest)")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                        .help("global-npm-setup のマニフェスト (package.json 等) のディレクトリ")
                }
            } else if model.selectedEcosystem == .composer, let cli = model.selectedSetupProfile?.globalCLIPath {
                Text("global-composer: \(cli)")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                if let manifest = model.selectedSetupProfile?.setupDir?.path {
                    Text("GLOBAL_COMPOSER_SETUP_DIR: \(manifest)")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
                Text("COMPOSER_HOME: \(model.resolvedComposerHomePath)")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
        }
    }

    private var listPackages: [GlobalPackageRow] {
        switch workspaceSection {
        case .installed:
            model.packages
        case .outdated:
            model.packages.filter { model.outdatedPackageNames.contains($0.name) }
        default:
            []
        }
    }

    @ViewBuilder
    private var packageList: some View {
        if listPackages.isEmpty, workspaceSection == .outdated {
            Text("Outdated パッケージはありません。Refresh で最新化できます。")
                .foregroundStyle(.secondary)
                .padding()
        }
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

    private var upgradeConfirmationTitle: String {
        switch model.selectedEcosystem {
        case .npm, .composer:
            "このパッケージを Upgrade しますか?"
        case .brew:
            "Upgrade しますか?"
        }
    }

    private func packageTitleRow(for pkg: GlobalPackageRow) -> some View {
        HStack(spacing: 6) {
            Text(pkg.name)
                .font(.headline)
            if model.outdatedPackageNames.contains(pkg.name) {
                Text("Update Available")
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
        if let entry = model.outdatedPackage(named: pkg.name),
           model.outdatedPackageNames.contains(pkg.name),
           let wanted = entry.wanted
        {
            let installed = entry.current ?? pkg.version ?? "?"
            Text("v\(installed) → v\(wanted)")
                .font(.caption)
                .foregroundStyle(.secondary)
        } else if let version = pkg.version {
            Text(version)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private func packageActions(for pkg: GlobalPackageRow) -> some View {
        let outdated = model.outdatedPackageNames.contains(pkg.name)
        let disabled = model.selectedSetupProfile?.isAvailable == false
        HStack(spacing: 8) {
            if outdated {
                Button("Upgrade") { confirmUpgradePackage = pkg.name }
                    .buttonStyle(.borderedProminent)
                    .disabled(disabled)
            }
            Button("Uninstall") { confirmUninstallPackage = pkg.name }
                .buttonStyle(.bordered)
                .disabled(disabled)
        }
    }

    @ViewBuilder
    private var operationHistoryPane: some View {
        let records = model.operationHistoryForWorkspace
        if records.isEmpty {
            VStack(spacing: 16) {
                Image(systemName: "clock.arrow.circlepath")
                    .font(.system(size: 48))
                    .foregroundStyle(.secondary)
                Text("操作履歴はまだありません。")
                    .font(.headline)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding()
        } else {
            List(records) { record in
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(record.packageName)
                            .font(.headline)
                        Text(Self.historyDateFormatter.string(from: record.date))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Text(record.kind.historyLabel)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 4)
            }
        }
    }

    private static let historyDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter
    }()

    private var securityPane: some View {
        VStack {
            Button("audit JSON を読込") { Task { await model.loadSecurityDetail() } }
                .disabled(model.selectedSetupProfile?.isAvailable == false)
                .padding(.top)
            if model.securityJSON.isEmpty {
                Text("Security セクション — audit JSON を表示します。")
                    .foregroundStyle(.secondary)
            } else {
                GroupBox("audit JSON") {
                    ScrollView {
                        Text(model.securityJSON)
                            .font(.system(.caption, design: .monospaced))
                    }
                    .frame(minHeight: 160)
                }
                .padding()
            }
        }
    }

    private var warningsPane: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let banner = model.runtimeBanner {
                Text(banner)
                    .padding()
            } else if model.workspaceWarningCount == 0 {
                Text("警告はありません。")
                    .foregroundStyle(.secondary)
                    .padding()
            } else {
                Text("ランタイム (Homebrew) の更新を CozyBrew で確認してください。")
                    .foregroundStyle(.secondary)
                    .padding()
            }
            Button("S2J CozyBrew を開く") { model.openCozyBrewApp() }
                .padding(.horizontal)
        }
    }

    private func placeholderPane(_ message: String) -> some View {
        Text(message)
            .foregroundStyle(.secondary)
            .padding()
    }

    private func copyWorkspaceLogToPasteboard() {
        let text = model.logText
        guard !text.isEmpty else { return }
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)
    }
}
