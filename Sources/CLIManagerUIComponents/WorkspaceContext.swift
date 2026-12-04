import CLIManagerAdapters
import CLIManagerCore
import Foundation

/// ワークスペース Pane が読み取り・命令に使う境界（[workspace_shell_spec.md §5.3](https://github.com/stein2nd/s2j-cli-manager/blob/main/docs/workspace_shell_spec.md)）。
@MainActor
public struct WorkspaceContext {
    /// Refresh / upgrade 等の UseCase 委譲先。
    public let model: AppModel

    public init(model: AppModel) {
        self.model = model
    }

    public var ecosystem: Ecosystem {
        model.selectedEcosystem
    }

    public var isBusy: Bool {
        model.isBusy
    }

    public var selectedSetupProfile: GlobalSetupProfile? {
        model.selectedSetupProfile
    }

    public var packages: [GlobalPackageRow] {
        model.packages
    }

    public var outdatedPackageNames: Set<String> {
        model.outdatedPackageNames
    }

    public func outdatedPackage(named packageName: String) -> OutdatedPackage? {
        model.outdatedPackage(named: packageName)
    }
}
