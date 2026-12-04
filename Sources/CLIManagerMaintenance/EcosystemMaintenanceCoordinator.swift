import CLIManagerAdapters
import Foundation
@_spi(S2JFriend) import S2JMaintenanceStore

/// アダプターで取得した npm / Composer の結果を Maintenance スナップショットにマージする。
enum EcosystemMaintenanceCoordinator {
    static let cliManagerBundleID = "com.s2j.CLIManager"

    /// npm の outdated / audit 結果をスナップショットの npm スライスに反映する。
    static func refreshNpm(
        adapter: NpmGlobalAdapter,
        merger: MaintenanceSnapshotMerger
    ) async throws {
        let check = try await adapter.runCheck()
        let audit = try? await adapter.runAuditJSON()
        let outdatedNames = check.packages.map(\.name)
        try merger.mergeComposerOrNpmSlice(slice: .npm, callerBundleID: cliManagerBundleID) { slice, _ in
            slice.producer = "com.s2j.cliManager"
            slice.counts.outdatedFormulae = outdatedNames.count
            slice.counts.openVulnerabilityCount = audit?.openCount
            slice.freshness.outdatedAt = check.parsedAt
            slice.freshness.vulnsAt = audit?.parsedAt
            slice.fingerprints.outdated = MaintenanceFingerprints.outdated(packages: outdatedNames)
            if let audit {
                slice.fingerprints.vulns = MaintenanceFingerprints.sha256Prefixed(audit.rawJSON)
            }
            slice.delta.outdatedFormulaeAdded = outdatedNames
        }
    }

    /// Composer の outdated / audit 結果をスナップショットの Composer スライスに反映する。
    static func refreshComposer(
        adapter: ComposerGlobalAdapter,
        merger: MaintenanceSnapshotMerger
    ) async throws {
        let check = try await adapter.runCheck()
        let audit = try? await adapter.runAuditJSON()
        let outdatedNames = check.packages.map(\.name)
        try merger.mergeComposerOrNpmSlice(slice: .composer, callerBundleID: cliManagerBundleID) { slice, _ in
            slice.producer = "com.s2j.cliManager"
            slice.counts.outdatedFormulae = outdatedNames.count
            if audit?.skipped == false {
                slice.counts.openVulnerabilityCount = audit?.openCount
                slice.freshness.vulnsAt = .init()
            }
            slice.freshness.outdatedAt = check.parsedAt
            slice.fingerprints.outdated = MaintenanceFingerprints.outdated(packages: outdatedNames)
            if let audit, !audit.skipped {
                slice.fingerprints.vulns = MaintenanceFingerprints.sha256Prefixed(audit.rawJSON)
            }
            slice.delta.outdatedFormulaeAdded = outdatedNames
        }
    }
}
