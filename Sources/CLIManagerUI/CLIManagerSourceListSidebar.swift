import Combine
import S2JSourceList
import SwiftUI

public enum CLIManagerWorkspaceSection: String, CaseIterable, Identifiable, Sendable {
    case warnings
    case security
    case installed
    case outdated
    case history
    case catalog

    public var id: String {
        rawValue
    }

    var title: String {
        switch self {
        case .warnings: "Warnings"
        case .security: "Security"
        case .installed: "Installed"
        case .outdated: "Outdated"
        case .history: "History"
        case .catalog: "Catalog"
        }
    }

    var icon: String {
        switch self {
        case .warnings: "exclamationmark.triangle.fill"
        case .security: "shield.lefthalf.filled"
        case .installed: "checkmark.circle.fill"
        case .outdated: "arrow.down.circle.fill"
        case .history: "clock.arrow.circlepath"
        case .catalog: "square.grid.2x2.fill"
        }
    }

    fileprivate var sourceListID: UUID {
        switch self {
        case .warnings:
            UUID(uuidString: "C0A70910-0001-4000-8000-434C494D0001")!
        case .security:
            UUID(uuidString: "C0A70910-0008-4000-8000-434C494D0008")!
        case .installed:
            UUID(uuidString: "C0A70910-0002-4000-8000-434C494D0002")!
        case .outdated:
            UUID(uuidString: "C0A70910-0003-4000-8000-434C494D0003")!
        case .history:
            UUID(uuidString: "C0A70910-0007-4000-8000-434C494D0007")!
        case .catalog:
            UUID(uuidString: "C0A70910-0006-4000-8000-434C494D0006")!
        }
    }
}

private enum CLIManagerSourceListRegistry {
    private static let installedPackagesGroupID =
        UUID(uuidString: "C0A70910-0010-4000-8000-434C494D0010")!
    private static let catalogGroupID =
        UUID(uuidString: "C0A70910-0011-4000-8000-434C494D0011")!
    private static let catalogPackagesID =
        UUID(uuidString: "C0A70910-0006-4000-8000-434C494D0006")!

    static let sectionByID: [UUID: CLIManagerWorkspaceSection] = {
        var map = Dictionary(uniqueKeysWithValues: CLIManagerWorkspaceSection.allCases.map { ($0.sourceListID, $0) })
        map[catalogPackagesID] = .catalog
        return map
    }()

    private static let itemsWithCountBadge: [CLIManagerWorkspaceSection] = [.installed, .outdated, .catalog]

    static func makeRootItems() -> [SourceItem] {
        func leaf(_ section: CLIManagerWorkspaceSection) -> SourceItem {
            SourceItem(
                id: section.sourceListID,
                title: section.title,
                icon: section.icon,
                badge: nil,
                isSelectable: true
            )
        }

        return [
            leaf(.warnings),
            leaf(.security),
            SourceItem.group(
                id: installedPackagesGroupID,
                title: "Installed packages",
                icon: "shippingbox.fill",
                children: [leaf(.installed), leaf(.outdated), leaf(.history)],
                isExpanded: true
            ),
            SourceItem.group(
                id: catalogGroupID,
                title: "Catalog",
                icon: "square.grid.2x2.fill",
                children: [
                    SourceItem(
                        id: catalogPackagesID,
                        title: "Packages",
                        icon: "cube.box.fill",
                        badge: nil,
                        isSelectable: true
                    ),
                ],
                isExpanded: true
            ),
        ]
    }

    static func syncCountBadges(
        service: SourceListService,
        installed: Int,
        outdated: Int,
        catalog: Int
    ) {
        let counts: [CLIManagerWorkspaceSection: Int] = [
            .installed: installed,
            .outdated: outdated,
            .catalog: catalog,
        ]
        for section in itemsWithCountBadge {
            guard let count = counts[section],
                  let found = service.findItem(id: section.sourceListID)
            else { continue }
            var updated = found.item
            let nextBadge = "\(count)"
            guard updated.badge != nextBadge else { continue }
            updated.badge = nextBadge
            service.updateItem(updated)
        }
    }
}

@MainActor
public final class CLIManagerSourceListAdapter: ObservableObject {
    public let service: SourceListService
    public let selectionManager: SelectionManager

    @Published public private(set) var selectedSection: CLIManagerWorkspaceSection = .installed

    private var isSyncingSelection = false
    private var cancellables = Set<AnyCancellable>()

    public init() {
        service = SourceListService(rootItems: CLIManagerSourceListRegistry.makeRootItems())
        selectionManager = SelectionManager(selectionMode: .single)
        selectionManager.selectItem(CLIManagerWorkspaceSection.installed.sourceListID)

        selectionManager.$selectedItemIds
            .receive(on: DispatchQueue.main)
            .sink { [weak self] ids in
                guard let self, !self.isSyncingSelection,
                      let id = ids.first,
                      let section = CLIManagerSourceListRegistry.sectionByID[id],
                      section != selectedSection else { return }
                selectedSection = section
            }
            .store(in: &cancellables)
    }

    func applyInitialSelectionIfNeeded() {
        guard selectionManager.selectedItemIds.isEmpty else { return }
        selectionManager.selectItem(CLIManagerWorkspaceSection.installed.sourceListID)
        selectedSection = .installed
    }

    func syncSidebarBadges(installed: Int, outdated: Int, catalog: Int = 0) {
        CLIManagerSourceListRegistry.syncCountBadges(
            service: service,
            installed: installed,
            outdated: outdated,
            catalog: catalog
        )
    }

    func warningsRowContent(item: SourceItem, warningCount: Int, isSelected: Bool) -> AnyView {
        AnyView(
            HStack {
                Text(item.title)
                    .foregroundColor(isSelected ? .white : .primary)
                    .lineLimit(1)
                Spacer(minLength: 8)
                if warningCount > 0 {
                    Text("\(warningCount)")
                        .font(.caption2)
                        .fontWeight(.semibold)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.orange.opacity(isSelected ? 0.45 : 0.25))
                        .foregroundColor(.orange)
                        .clipShape(Capsule())
                }
            }
        )
    }

    func securityRowContent(
        item: SourceItem,
        vulnerableCount: Int,
        lastRefreshSucceeded: Bool,
        isSelected: Bool
    ) -> AnyView {
        AnyView(
            HStack {
                Text(item.title)
                    .foregroundColor(isSelected ? .white : .primary)
                    .lineLimit(1)
                Spacer(minLength: 8)
                securitySidebarBadge(
                    vulnerableCount: vulnerableCount,
                    lastRefreshSucceeded: lastRefreshSucceeded,
                    isSelected: isSelected
                )
            }
        )
    }

    @ViewBuilder
    private func securitySidebarBadge(
        vulnerableCount: Int,
        lastRefreshSucceeded: Bool,
        isSelected: Bool
    ) -> some View {
        if vulnerableCount > 0 {
            Text("\(vulnerableCount)")
                .font(.caption2)
                .fontWeight(.semibold)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(Color.red.opacity(isSelected ? 0.55 : 0.25))
                .foregroundColor(isSelected ? Color.white : Color.red)
                .clipShape(Capsule())
        } else if lastRefreshSucceeded {
            Text("0")
                .font(.caption2)
                .fontWeight(.semibold)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(Color.green.opacity(isSelected ? 0.55 : 0.22))
                .foregroundColor(isSelected ? Color.white : Color.green)
                .clipShape(Capsule())
        }
    }

    func defaultRowContent(item: SourceItem, isSelected: Bool) -> AnyView {
        AnyView(
            Text(item.title)
                .foregroundColor(isSelected ? .white : .primary)
                .lineLimit(1)
        )
    }
}

public struct CLIManagerSourceListSidebar: View {
    @ObservedObject private var adapter: CLIManagerSourceListAdapter
    @Bindable private var model: AppModel
    @Binding private var section: CLIManagerWorkspaceSection

    public init(adapter: CLIManagerSourceListAdapter, model: AppModel, section: Binding<CLIManagerWorkspaceSection>) {
        self.adapter = adapter
        self.model = model
        _section = section
    }

    public var body: some View {
        S2JSourceList.SidebarView(
            service: adapter.service,
            selectionManager: adapter.selectionManager,
            allowsMultipleSelection: false,
            customRowContent: { item in
                let isSelected = adapter.selectionManager.isSelected(item.id)
                guard let mapped = CLIManagerSourceListRegistry.sectionByID[item.id] else {
                    return adapter.defaultRowContent(item: item, isSelected: isSelected)
                }
                switch mapped {
                case .warnings:
                    return adapter.warningsRowContent(
                        item: item,
                        warningCount: model.workspaceWarningCount,
                        isSelected: isSelected
                    )
                case .security:
                    return adapter.securityRowContent(
                        item: item,
                        vulnerableCount: model.workspaceSecurityVulnerabilityCount,
                        lastRefreshSucceeded: model.workspaceSecurityRefreshSucceeded,
                        isSelected: isSelected
                    )
                default:
                    return adapter.defaultRowContent(item: item, isSelected: isSelected)
                }
            }
        )
        .onAppear {
            adapter.applyInitialSelectionIfNeeded()
            syncBadges()
            section = adapter.selectedSection
        }
        .onChange(of: adapter.selectedSection) { _, newValue in
            section = newValue
        }
        .onChange(of: model.packages.count) { _, _ in syncBadges() }
        .onChange(of: model.selectedEcosystem) { _, _ in syncBadges() }
        .onChange(of: model.npmOutdatedPackageNames.count) { _, _ in syncBadges() }
        .onChange(of: model.composerOutdatedPackageNames.count) { _, _ in syncBadges() }
        .onChange(of: model.workspaceWarningCount) { _, _ in syncBadges() }
        .onChange(of: model.workspaceSecurityVulnerabilityCount) { _, _ in syncBadges() }
    }

    private func syncBadges() {
        adapter.syncSidebarBadges(
            installed: model.packages.count,
            outdated: model.outdatedPackageNames.count,
            catalog: 0
        )
    }
}
