import CLIManagerCore
import SwiftUI

/// ルート・ナビ TOP / Homebrew / npm / Composer（[workspace_shell_spec.md §2](https://github.com/stein2nd/s2j-cli-manager/blob/main/docs/workspace_shell_spec.md)）。
public enum RootNavigationTab: String, CaseIterable, Identifiable, Sendable {
    case top
    case homebrew
    case npm
    case composer

    public var id: String {
        rawValue
    }
}

public struct RootShellView: View {
    @Bindable var model: AppModel
    @State private var rootTab: RootNavigationTab = .top

    public init(model: AppModel) {
        self.model = model
    }

    public var body: some View {
        rootContent
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Picker("", selection: $rootTab) {
                        Text(CLIManagerL10n.tabTop).tag(RootNavigationTab.top)
                        Text(CLIManagerL10n.tabHomebrew).tag(RootNavigationTab.homebrew)
                        Text(CLIManagerL10n.tabNpm).tag(RootNavigationTab.npm)
                        Text(CLIManagerL10n.tabComposer).tag(RootNavigationTab.composer)
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .frame(maxWidth: 380)
                }
            }
            .onChange(of: rootTab) { _, newTab in
                applyRootTabChange(newTab)
            }
            .alert(CLIManagerL10n.cozyBrewMissingTitle, isPresented: $model.showsCozyBrewMissingAlert) {
                Button(CLIManagerL10n.cozyBrewMissingOpenGuide) {
                    model.openCozyBrewInstallGuide()
                }
                Button(CLIManagerL10n.cozyBrewMissingDismiss, role: .cancel) {}
            } message: {
                Text(CLIManagerL10n.cozyBrewMissingMessage)
            }
    }

    @ViewBuilder
    private var rootContent: some View {
        switch rootTab {
        case .top:
            NavigationStack {
                DashboardView(model: model)
            }
        case .homebrew:
            NavigationStack {
                HomebrewLaunchView(model: model)
            }
        case .npm:
            MainWorkspaceShell(model: model, ecosystem: .npm)
        case .composer:
            MainWorkspaceShell(model: model, ecosystem: .composer)
        }
    }

    private func applyRootTabChange(_ tab: RootNavigationTab) {
        switch tab {
        case .top:
            break
        case .homebrew:
            model.openCozyBrewApp()
        case .npm:
            model.selectedEcosystem = .npm
            model.reloadSetupProfiles()
        case .composer:
            model.selectedEcosystem = .composer
            model.reloadSetupProfiles()
        }
    }
}

/// Homebrew タブ — CozyBrew 起動のみ（§7）。
public struct HomebrewLaunchView: View {
    @Bindable var model: AppModel

    public init(model: AppModel) {
        self.model = model
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(CLIManagerL10n.homebrewTabTitle)
                .font(.title2)
            Text(CLIManagerL10n.homebrewTabBody)
                .foregroundStyle(.secondary)
            Button(CLIManagerL10n.openCozyBrew) { model.openCozyBrewApp() }
                .buttonStyle(.borderedProminent)
            Button(CLIManagerL10n.openCozyBrewSecurity) { model.openCozyBrewSecurity() }
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .navigationTitle(CLIManagerL10n.tabHomebrew)
    }
}
