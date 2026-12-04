import CLIManagerCore
import Foundation
import S2JMaintenanceStore

/// Maintenance Store からダッシュボード行の読み込みと npm / Composer の確認（ack）を提供する。
public struct MaintenanceDashboardService: Sendable {
    /// サービスインスタンスを生成する。
    public init() {}

    /// スナップショットとユーザー状態から全エコシステムのダッシュボード行を読み込む。
    public func loadRows() throws -> [DashboardEcosystemRow] {
        let snapshot = try MaintenanceSnapshotReader.load()
        let userState = try MaintenanceUserStateStore().load()
        return [
            DashboardRowBuilder.brewRow(from: snapshot?.slices.brew, userState: userState),
            DashboardRowBuilder.npmRow(from: snapshot?.slices.npm, userState: userState),
            DashboardRowBuilder.composerRow(from: snapshot?.slices.composer, userState: userState),
        ]
    }

    /// 指定エコシステム（npm / Composer）の現行フィンガープリントをユーザー確認済みとして保存する。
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

    /// Brew スナップショットからランタイム系（node / php / composer）の outdated 公式名を抽出する。
    public func runtimeOutdatedFormulae(from snapshot: MaintenanceSnapshot?) -> Set<String> {
        let names = snapshot?.slices.brew?.delta.outdatedFormulaeAdded ?? []
        let targets: Set = ["node", "php", "composer"]
        return Set(names.filter { targets.contains($0) })
    }
}
