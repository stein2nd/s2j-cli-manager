import CLIManagerCore
import Foundation
import S2JMaintenanceStore

/// ダッシュボード行が利用不可な理由（表示文言は UI の `CLIManagerL10n` で解決）。
public enum DashboardRowUnavailableReason: Sendable, Equatable {
    case noSnapshot
    case notFetched
}

/// ダッシュボードに表示するエコシステム（Homebrew / npm / Composer）1 行分の集計と状態。
public struct DashboardEcosystemRow: Sendable, Identifiable, Equatable {
    /// `Identifiable` 用の ID（対象エコシステムと同じ）。
    public var id: Ecosystem {
        ecosystem
    }

    /// 表示対象のエコシステム。
    public let ecosystem: Ecosystem
    /// 更新が必要なパッケージ数（未取得時は `nil`）。
    public var outdatedCount: Int?
    /// 警告の件数（該当しないエコシステムでは `nil`）。
    public var warningCount: Int?
    /// セキュリティ上の懸念件数。
    public var securityCount: Int?
    /// データの鮮度を人が読める形で要約した文字列。
    public var freshnessSummary: String
    /// ユーザーが前回確認した指紋以降に新しい情報があるか。
    public var hasNewSinceAck: Bool
    /// 暫定データとして古いとみなすか（一定期間更新なし）。
    public var isStaleProvisional: Bool
    /// スナップショット等が取れず行全体が利用不可か。
    public var unavailable: Bool
    /// 利用不可時の理由コード（利用可能なら `nil`）。
    public var unavailableReason: DashboardRowUnavailableReason?
}

/// メンテナンススナップショットとユーザー状態からダッシュボード行モデルを組み立てる。
public enum DashboardRowBuilder {
    private static let staleInterval: TimeInterval = 60 * 60 * 24

    /// Homebrew スライスからダッシュボード行を構築する。
    public static func brewRow(
        from slice: BrewMaintenanceSlice?,
        userState: MaintenanceUserState?
    ) -> DashboardEcosystemRow {
        let outdated = (slice?.counts.outdatedFormulae ?? 0) + (slice?.counts.outdatedCasks ?? 0)
        let warnings = slice?.counts.doctorWarnings
        let security = slice?.counts.vulnerableFormulaCount
        let generated = slice?.generatedAt
        let stale = isProvisional(generatedAt: generated)
        let ack = userState?.acknowledgments.brew?.vulns?.fingerprint
        let vulnsFingerprint = slice?.fingerprints.vulns
        let hasNew = vulnsFingerprint != nil && vulnsFingerprint != ack
        return DashboardEcosystemRow(
            ecosystem: .brew,
            outdatedCount: outdated,
            warningCount: warnings,
            securityCount: security,
            freshnessSummary: formatFreshness(generated),
            hasNewSinceAck: hasNew,
            isStaleProvisional: stale,
            unavailable: slice == nil,
            unavailableReason: slice == nil ? .noSnapshot : nil
        )
    }

    /// npm スライスからダッシュボード行を構築する。
    public static func npmRow(
        from slice: BrewMaintenanceSlice?,
        userState: MaintenanceUserState?
    ) -> DashboardEcosystemRow {
        ecosystemSliceRow(.npm, slice: slice, userState: userState?.acknowledgments.npm)
    }

    /// Composer スライスからダッシュボード行を構築する。
    public static func composerRow(
        from slice: BrewMaintenanceSlice?,
        userState: MaintenanceUserState?
    ) -> DashboardEcosystemRow {
        ecosystemSliceRow(.composer, slice: slice, userState: userState?.acknowledgments.composer)
    }

    /// npm / Composer 共通のスライス→行変換。
    private static func ecosystemSliceRow(
        _ ecosystem: Ecosystem,
        slice: BrewMaintenanceSlice?,
        userState: MaintenanceAxisAcknowledgment?
    ) -> DashboardEcosystemRow {
        let outdated = slice?.counts.outdatedFormulae
        let security = slice?.counts.openVulnerabilityCount
        let stale = isProvisional(generatedAt: slice?.generatedAt)
        let combinedFingerprint = sliceFingerprint(slice)
        let hasNew = combinedFingerprint != nil && combinedFingerprint != userState?.fingerprint
        return DashboardEcosystemRow(
            ecosystem: ecosystem,
            outdatedCount: outdated,
            warningCount: nil,
            securityCount: security,
            freshnessSummary: formatFreshness(slice?.generatedAt),
            hasNewSinceAck: hasNew,
            isStaleProvisional: stale,
            unavailable: slice == nil,
            unavailableReason: slice == nil ? .notFetched : nil
        )
    }

    /// outdated と脆弱性指紋を結合した確認用フィンガープリント。
    private static func sliceFingerprint(_ slice: BrewMaintenanceSlice?) -> String? {
        guard let slice else { return nil }
        let parts = [
            slice.fingerprints.outdated ?? "",
            slice.fingerprints.vulns ?? "",
        ]
        return parts.joined(separator: "|")
    }

    /// 生成日時が古く暫定扱いにすべきかを判定する。
    private static func isProvisional(generatedAt: Date?) -> Bool {
        guard let generatedAt else { return true }
        return Date().timeIntervalSince(generatedAt) > staleInterval
    }

    /// 日時を相対表現の鮮度文字列に整形する。
    private static func formatFreshness(_ date: Date?) -> String {
        guard let date else { return "—" }
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}
