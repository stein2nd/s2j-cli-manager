import CLIManagerCore
import SwiftUI

/// サイドバー右上などに表示する簡易バッジ（v1）。
public struct WorkspaceSidebarBadge: Sendable, Equatable {
    public let text: String
    public init(text: String) {
        self.text = text
    }
}

/// npm / Composer ワークスペースの契約（[workspace_shell_spec.md §5.1](https://github.com/stein2nd/s2j-cli-manager/blob/main/docs/workspace_shell_spec.md)）。
@MainActor
public protocol EcosystemWorkspaceProviding {
    var ecosystem: Ecosystem { get }
    var rootTabTitle: String { get }

    func makeSidebarSections() -> [CLIManagerWorkspaceSection]
    func badges(for section: CLIManagerWorkspaceSection) -> WorkspaceSidebarBadge?
    func onSelect(section: CLIManagerWorkspaceSection, context: WorkspaceContext) async

    associatedtype PaneBody: View
    @ViewBuilder func pane(for section: CLIManagerWorkspaceSection, context: WorkspaceContext) -> PaneBody
}

/// ワークスペース・シェル手順 §4 の `onSelect` 遅延処理（Security / Catalog）。
@MainActor
public enum WorkspaceShellSelectionEffects {
    public static func apply(section: CLIManagerWorkspaceSection, context: WorkspaceContext) async {
        switch section {
        case .security:
            await context.model.loadSecurityDetail()
        case .catalog:
            await context.model.noteCatalogSectionOpened()
        case .environment:
            await context.model.loadEnvironmentSnapshot()
        default:
            break
        }
    }
}
