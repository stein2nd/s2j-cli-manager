import CLIManagerCore
import CLIManagerMaintenance
import SwiftUI

/// メンテナンス概要とエコシステム別サマリーを表示するダッシュボード。
public struct DashboardView: View {
    @Bindable var model: AppModel

    /// 共有アプリモデルを受け取って初期化する。
    public init(model: AppModel) {
        self.model = model
    }

    /// ダッシュボードのリスト UI。
    public var body: some View {
        List {
            if let banner = model.runtimeBanner {
                Section {
                    Text(banner)
                        .foregroundStyle(.orange)
                    Button(CLIManagerL10n.openCozyBrew) { model.openCozyBrewSecurity() }
                }
            }
            if let storeBanner = model.maintenanceStoreBanner {
                Section(CLIManagerL10n.dashboardMaintenanceStoreSection) {
                    Text(storeBanner)
                        .font(.caption)
                        .foregroundStyle(.orange)
                        .textSelection(.enabled)
                }
            }
            Section(CLIManagerL10n.dashboardDailyMaintenanceSection) {
                Button(CLIManagerL10n.dashboardTourRefresh) {
                    Task { await model.runTourRefresh() }
                }
                .disabled(model.isBusy)
            }
            Section {
                VStack(alignment: .leading, spacing: 4) {
                    Text(CLIManagerL10n.dashboardBrewDelegation)
                    Text(CLIManagerL10n.dashboardAppScope)
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
            Section(CLIManagerL10n.dashboardEcosystemSection) {
                ForEach(model.rows) { row in
                    EcosystemRowView(row: row, model: model)
                }
            }
        }
        .navigationTitle(CLIManagerL10n.dashboardTitle)
        .toolbar {
            Button(CLIManagerL10n.dashboardReload) { model.reloadDashboard() }
        }
    }
}

/// ダッシュボード上の単一エコシステム行。
struct EcosystemRowView: View {
    let row: DashboardEcosystemRow
    @Bindable var model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(CLIManagerL10n.ecosystemDisplayName(row.ecosystem))
                    .font(.headline)
                if row.isStaleProvisional {
                    Text(CLIManagerL10n.badgeProvisional)
                        .font(.caption)
                        .padding(.horizontal, 4)
                        .background(.yellow.opacity(0.3))
                        .clipShape(RoundedRectangle(cornerRadius: 4))
                }
                if row.hasNewSinceAck {
                    Text(CLIManagerL10n.badgeNew)
                        .font(.caption)
                        .foregroundStyle(.red)
                }
            }
            if let reason = row.unavailableReason, row.unavailable {
                Text(CLIManagerL10n.dashboardUnavailable(reason))
                    .foregroundStyle(.secondary)
            } else {
                HStack(spacing: 12) {
                    metric(CLIManagerL10n.metricOutdated, row.outdatedCount)
                    if row.ecosystem == .brew {
                        metric(CLIManagerL10n.metricWarnings, row.warningCount)
                    }
                    metric(CLIManagerL10n.metricSecurity, row.securityCount)
                }
                Text(CLIManagerL10n.dashboardFreshness(row.freshnessSummary))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            if row.ecosystem == .brew {
                HStack(spacing: 8) {
                    Button(CLIManagerL10n.openCozyBrew) { model.openCozyBrewApp() }
                    Button(CLIManagerL10n.openCozyBrewSecurity) { model.openCozyBrewSecurity() }
                }
            } else {
                Button(CLIManagerL10n.refresh) {
                    Task { await model.refreshEcosystem(row.ecosystem) }
                }
            }
        }
        .padding(.vertical, 4)
    }

    /// メトリック名と数値を縦並びで表示する小さなラベル。
    private func metric(_ title: String, _ value: Int?) -> some View {
        VStack {
            Text(title).font(.caption2)
            Text(value.map { "\($0)" } ?? CLIManagerL10n.emDash)
        }
    }
}
