import CLIManagerCore
import Foundation

extension GlobalOperationRecord.Kind {
    /// 操作履歴一覧に表示する種別ラベル。
    var historyLabel: String {
        switch self {
        case .upgrade: CLIManagerL10n.historyUpgrade
        case .uninstall: CLIManagerL10n.historyUninstall
        }
    }
}
