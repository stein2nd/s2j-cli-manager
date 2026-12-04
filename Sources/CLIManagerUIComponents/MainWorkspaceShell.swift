import AppKit
import CLIManagerCore
import SwiftUI

/// ワークスペース・シェル固定手順 §4（[workspace_shell_spec.md](https://github.com/stein2nd/s2j-cli-manager/blob/main/docs/workspace_shell_spec.md)）。
public struct MainWorkspaceShell: View {
    @Bindable private var model: AppModel
    private let workspaceEcosystem: Ecosystem
    private let provider: GlobalEcosystemWorkspaceProvider

    @StateObject private var sourceListAdapter = CLIManagerSourceListAdapter()
    @State private var workspaceSection: CLIManagerWorkspaceSection = .installed
    @State private var searchText = ""

    private var context: WorkspaceContext {
        WorkspaceContext(model: model)
    }

    public init(model: AppModel, ecosystem: Ecosystem) {
        _model = Bindable(model)
        precondition(ecosystem == .npm || ecosystem == .composer)
        workspaceEcosystem = ecosystem
        provider = GlobalEcosystemWorkspaceProvider(ecosystem: ecosystem)
    }

    public var body: some View {
        NavigationSplitView {
            CLIManagerSourceListSidebar(adapter: sourceListAdapter, model: model, section: $workspaceSection)
                .navigationSplitViewColumnWidth(min: 200, ideal: 220)
        } detail: {
            workspaceDetail
        }
        .task(id: workspaceEcosystem) {
            model.selectedEcosystem = workspaceEcosystem
            model.beginWorkspaceRefresh()
            model.reloadSetupProfiles()
            await model.refreshWorkspace()
        }
        .onChange(of: model.selectedSetupProfileId) {
            model.applySelectedSetupProfileFromPicker()
            Task { await model.refreshWorkspace() }
        }
        .onChange(of: workspaceSection) { _, newSection in
            if !showsSearchBar(for: newSection) {
                searchText = ""
            }
            Task { await provider.onSelect(section: newSection, context: context) }
        }
    }

    private var showsSearchBar: Bool {
        showsSearchBar(for: workspaceSection)
    }

    private func showsSearchBar(for section: CLIManagerWorkspaceSection) -> Bool {
        switch section {
        case .installed, .outdated, .history, .catalog: true
        default: false
        }
    }

    private var workspaceDetail: some View {
        VStack(alignment: .leading, spacing: 0) {
            if showsSearchBar {
                WorkspacePackageSearchBar(text: $searchText) {
                    submitWorkspaceSearch()
                }
                Divider()
            }

            WorkspaceSetupHeader(model: model)

            provider.pane(for: workspaceSection, context: context)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .clipped()
                .environment(\.workspaceSearchText, $searchText)

            Divider()

            WorkspaceLogFooter(model: model)

            HStack {
                Button(CLIManagerL10n.refresh) { Task { await model.refreshWorkspace() } }
                    .disabled(model.selectedSetupProfile?.isAvailable == false)
                Button(CLIManagerL10n.workspaceAcknowledge) { model.acknowledgeCurrent() }
            }
            .padding(.bottom)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .overlay {
            if model.isBusy {
                ProgressView().scaleEffect(1.5)
            }
        }
    }

    private func submitWorkspaceSearch() {
        guard workspaceSection == .catalog, workspaceEcosystem == .composer else { return }
        Task { await model.searchComposerCatalog(query: searchText) }
    }
}

// MARK: - Shared chrome

struct WorkspaceSetupHeader: View {
    @Bindable var model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            setupProfilePicker.padding()

            if model.selectedEcosystem == .composer, model.composerNeedsInstall {
                Text(CLIManagerL10n.composerMissingProject)
                    .foregroundStyle(.orange)
                    .padding(.horizontal)
            }

            if model.selectedSetupProfile?.isAvailable == false {
                Text(CLIManagerL10n.setupUnavailable)
                    .foregroundStyle(.orange)
                    .padding(.horizontal)
            }

            if let storeBanner = model.maintenanceStoreBanner {
                Text(storeBanner)
                    .font(.caption)
                    .foregroundStyle(.orange)
                    .textSelection(.enabled)
                    .padding(.horizontal)
            }
        }
    }

    private var setupProfilePicker: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(CLIManagerL10n.workspaceSetupTool)
                .font(.caption)
                .foregroundStyle(.secondary)
            Picker(CLIManagerL10n.workspaceSetupTool, selection: $model.selectedSetupProfileId) {
                ForEach(model.setupProfiles) { profile in
                    Text(profile.title).tag(profile.id)
                }
            }
            .labelsHidden()
            .pickerStyle(.menu)
        }
    }
}

struct WorkspaceLogFooter: View {
    @Bindable var model: AppModel

    var body: some View {
        GroupBox {
            ScrollView {
                Text(model.logText.isEmpty ? CLIManagerL10n.emDash : model.logText)
                    .font(.system(.body, design: .monospaced))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .textSelection(.enabled)
            }
            .frame(height: 120)
        } label: {
            HStack {
                Text(CLIManagerL10n.workspaceLog)
                Spacer()
                Button(CLIManagerL10n.workspaceCopyLog) { copyWorkspaceLogToPasteboard() }
                    .disabled(model.logText.isEmpty)
                    .help(CLIManagerL10n.workspaceCopyLogHelp)
            }
        }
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
