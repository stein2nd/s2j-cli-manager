import CLIManagerCore
import SwiftUI

/// npm / Composer ワークスペース（後方互換の薄いラッパー）。
public struct WorkspaceView: View {
    @Bindable var model: AppModel

    public init(model: AppModel) {
        self.model = model
    }

    public var body: some View {
        switch model.selectedEcosystem {
        case .npm, .composer:
            MainWorkspaceShell(model: model, ecosystem: model.selectedEcosystem)
        case .brew:
            HomebrewLaunchView(model: model)
        }
    }
}
