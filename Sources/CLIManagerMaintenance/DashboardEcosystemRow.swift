import CLIManagerCore
import Foundation
import S2JMaintenanceStore

public struct DashboardEcosystemRow: Sendable, Identifiable, Equatable {
    public var id: Ecosystem {
        ecosystem
    }

    public let ecosystem: Ecosystem
    public var outdatedCount: Int?
    public var warningCount: Int?
    public var securityCount: Int?
    public var freshnessSummary: String
    public var hasNewSinceAck: Bool
    public var isStaleProvisional: Bool
    public var unavailable: Bool
    public var unavailableMessage: String?
}

public enum DashboardRowBuilder {
    private static let staleInterval: TimeInterval = 60 * 60 * 24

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
            unavailableMessage: slice == nil ? "スナップショットなし" : nil
        )
    }

    public static func npmRow(
        from slice: BrewMaintenanceSlice?,
        userState: MaintenanceUserState?
    ) -> DashboardEcosystemRow {
        ecosystemSliceRow(.npm, slice: slice, userState: userState?.acknowledgments.npm)
    }

    public static func composerRow(
        from slice: BrewMaintenanceSlice?,
        userState: MaintenanceUserState?
    ) -> DashboardEcosystemRow {
        ecosystemSliceRow(.composer, slice: slice, userState: userState?.acknowledgments.composer)
    }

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
            unavailableMessage: slice == nil ? "未取得 — Refresh" : nil
        )
    }

    private static func sliceFingerprint(_ slice: BrewMaintenanceSlice?) -> String? {
        guard let slice else { return nil }
        let parts = [
            slice.fingerprints.outdated ?? "",
            slice.fingerprints.vulns ?? "",
        ]
        return parts.joined(separator: "|")
    }

    private static func isProvisional(generatedAt: Date?) -> Bool {
        guard let generatedAt else { return true }
        return Date().timeIntervalSince(generatedAt) > staleInterval
    }

    private static func formatFreshness(_ date: Date?) -> String {
        guard let date else { return "—" }
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}
