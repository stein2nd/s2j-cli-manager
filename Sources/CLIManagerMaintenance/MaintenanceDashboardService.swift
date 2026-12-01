import CLIManagerCore
import Foundation
import S2JMaintenanceStore

public struct MaintenanceDashboardService: Sendable {
    public init() {}

    public func loadRows() throws -> [DashboardEcosystemRow] {
        let snapshot = try MaintenanceSnapshotReader.load()
        let userState = try MaintenanceUserStateStore().load()
        return [
            DashboardRowBuilder.brewRow(from: snapshot?.slices.brew, userState: userState),
            DashboardRowBuilder.npmRow(from: snapshot?.slices.npm, userState: userState),
            DashboardRowBuilder.composerRow(from: snapshot?.slices.composer, userState: userState),
        ]
    }

    public func acknowledge(ecosystem: Ecosystem) throws {
        guard ecosystem == .npm || ecosystem == .composer else { return }
        let snapshot = try MaintenanceSnapshotReader.load()
        let store = MaintenanceUserStateStore()
        var state = try store.load() ?? MaintenanceUserState()
        let slice = ecosystem == .npm ? snapshot?.slices.npm : snapshot?.slices.composer
        let fingerprint = [slice?.fingerprints.outdated, slice?.fingerprints.vulns]
            .compactMap(\.self)
            .joined(separator: "|")
        let ack = MaintenanceAxisAcknowledgment(
            acknowledgedAt: .init(),
            fingerprint: fingerprint.isEmpty ? nil : fingerprint
        )
        if ecosystem == .npm {
            state.acknowledgments.npm = ack
        } else {
            state.acknowledgments.composer = ack
        }
        try store.save(state)
    }

    public func runtimeOutdatedFormulae(from snapshot: MaintenanceSnapshot?) -> Set<String> {
        let names = snapshot?.slices.brew?.delta.outdatedFormulaeAdded ?? []
        let targets: Set = ["node", "php", "composer"]
        return Set(names.filter { targets.contains($0) })
    }
}
