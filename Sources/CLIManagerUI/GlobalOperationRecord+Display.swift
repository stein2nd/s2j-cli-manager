import CLIManagerCore
import Foundation

extension GlobalOperationRecord.Kind {
    var historyLabel: String {
        switch self {
        case .upgrade: "Upgrade"
        case .uninstall: "Uninstall"
        }
    }
}
