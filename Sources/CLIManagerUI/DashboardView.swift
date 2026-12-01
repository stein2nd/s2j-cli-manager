import CLIManagerCore
import CLIManagerMaintenance
import SwiftUI

public struct DashboardView: View {
    @Bindable var model: AppModel

    public init(model: AppModel) {
        self.model = model
    }

    public var body: some View {
        List {
            if let banner = model.runtimeBanner {
                Section {
                    Text(banner)
                        .foregroundStyle(.orange)
                    Button("CozyBrew を開く") { model.openCozyBrewSecurity() }
                }
            }
            Section("毎日メンテナンス (推奨順 — ブロックしない)") {
                Button("brew → npm → Composer を順に Refresh") {
                    Task { await model.runTourRefresh() }
                }
                .disabled(model.isBusy)
            }
            Section {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Homebrew (brew) の実行・Upgrade・Security 詳細は S2J CozyBrew が担当します。")
                    Text("本アプリは Maintenance Store 読取と npm / Composer global 用です。")
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
            Section("エコシステム") {
                ForEach(model.rows) { row in
                    EcosystemRowView(row: row, model: model)
                }
            }
        }
        .navigationTitle("ダッシュボード")
        .toolbar {
            Button("再読込") { model.reloadDashboard() }
        }
    }
}

struct EcosystemRowView: View {
    let row: DashboardEcosystemRow
    @Bindable var model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(row.ecosystem.displayName)
                    .font(.headline)
                if row.isStaleProvisional {
                    Text("provisional")
                        .font(.caption)
                        .padding(.horizontal, 4)
                        .background(.yellow.opacity(0.3))
                        .clipShape(RoundedRectangle(cornerRadius: 4))
                }
                if row.hasNewSinceAck {
                    Text("新規")
                        .font(.caption)
                        .foregroundStyle(.red)
                }
            }
            if let msg = row.unavailableMessage, row.unavailable {
                Text(msg)
                    .foregroundStyle(.secondary)
            } else {
                HStack(spacing: 12) {
                    metric("Outdated", row.outdatedCount)
                    if row.ecosystem == .brew {
                        metric("Warnings", row.warningCount)
                    }
                    metric("Security", row.securityCount)
                }
                Text("鮮度: \(row.freshnessSummary)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            if row.ecosystem == .brew {
                HStack(spacing: 8) {
                    Button("S2J CozyBrew を開く") { model.openCozyBrewApp() }
                    Button("Security 詳細") { model.openCozyBrewSecurity() }
                }
            } else {
                Button("Refresh") {
                    Task { await model.refreshEcosystem(row.ecosystem) }
                }
            }
        }
        .padding(.vertical, 4)
    }

    private func metric(_ title: String, _ value: Int?) -> some View {
        VStack {
            Text(title).font(.caption2)
            Text(value.map { "\($0)" } ?? "—")
        }
    }
}
