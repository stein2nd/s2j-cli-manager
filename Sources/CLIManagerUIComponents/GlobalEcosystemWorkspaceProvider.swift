import CLIManagerCore
import SwiftUI

public typealias NpmWorkspaceUI = GlobalEcosystemWorkspaceProvider
public typealias ComposerWorkspaceUI = GlobalEcosystemWorkspaceProvider

/// npm / Composer 共通の `EcosystemWorkspaceProviding` 実装。
@MainActor
public struct GlobalEcosystemWorkspaceProvider: EcosystemWorkspaceProviding {
    public let ecosystem: Ecosystem

    public init(ecosystem: Ecosystem) {
        precondition(ecosystem == .npm || ecosystem == .composer, "Workspace provider is for npm or Composer only.")
        self.ecosystem = ecosystem
    }

    public var rootTabTitle: String {
        CLIManagerL10n.ecosystemDisplayName(ecosystem)
    }

    public func makeSidebarSections() -> [CLIManagerWorkspaceSection] {
        [
            .warnings,
            .environment,
            .security,
            .installed,
            .outdated,
            .history,
            .catalog,
        ]
    }

    public func badges(for _: CLIManagerWorkspaceSection) -> WorkspaceSidebarBadge? {
        nil
    }

    public func onSelect(section: CLIManagerWorkspaceSection, context: WorkspaceContext) async {
        await WorkspaceShellSelectionEffects.apply(section: section, context: context)
    }

    public func pane(for section: CLIManagerWorkspaceSection, context: WorkspaceContext) -> some View {
        switch section {
        case .installed, .outdated:
            WorkspaceInstalledOutdatedPane(context: context, section: section)
        case .security:
            WorkspaceSecurityPane(context: context)
        case .warnings:
            WorkspaceWarningsPane(context: context)
        case .history:
            WorkspaceHistoryPane(context: context)
        case .environment:
            WorkspaceEnvironmentPane(context: context)
        case .catalog:
            WorkspaceCatalogPane(context: context)
        }
    }
}
