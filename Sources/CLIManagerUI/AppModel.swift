import CLIManagerAdapters
import CLIManagerCore
import CLIManagerMaintenance
import Foundation
import Observation
import S2JMaintenanceStore

@MainActor
@Observable
public final class AppModel {
    public var rows: [DashboardEcosystemRow] = []
    public var packages: [GlobalPackageRow] = []
    public var npmOutdatedPackages: [OutdatedPackage] = []
    public var composerOutdatedPackages: [OutdatedPackage] = []
    public var npmOutdatedPackageNames: Set<String> = []
    public var composerOutdatedPackageNames: Set<String> = []

    public var outdatedPackageNames: Set<String> {
        switch selectedEcosystem {
        case .npm:
            npmOutdatedPackageNames
        case .composer:
            composerOutdatedPackageNames
        case .brew:
            []
        }
    }

    private var workspaceLogs: [Ecosystem: String] = [:]

    /// ワークスペース下部ログ。エコシステムごとに保持し、表示は選択中のタブのもののみ。
    public var logText: String {
        workspaceLogs[selectedEcosystem] ?? ""
    }

    public var isBusy = false
    public var selectedEcosystem: Ecosystem = .npm
    public var runtimeBanner: String?
    public var securityJSON: String = ""
    public var tourRecommended: [Ecosystem] = [.brew, .npm, .composer]
    public var composerNeedsInstall = false
    public var setupProfiles: [GlobalSetupProfile] = []
    public var selectedSetupProfileId: String = ""
    public var operationHistory: [GlobalOperationRecord] = []

    private let dashboard = MaintenanceDashboardService()
    private let operationHistoryStore = GlobalOperationHistoryStore()
    private var npmAdapter: any NpmGlobalAdapter = GlobalNpmProcessAdapter()
    private var composerAdapter: any ComposerGlobalAdapter = GlobalComposerProcessAdapter()

    public var selectedSetupProfile: GlobalSetupProfile? {
        setupProfiles.first { $0.id == selectedSetupProfileId }
    }

    public var workspaceWarningCount: Int {
        let snapshot = try? MaintenanceSnapshotReader.load()
        let runtime = dashboard.runtimeOutdatedFormulae(from: snapshot)
        switch selectedEcosystem {
        case .npm:
            return runtime.contains("node") ? 1 : 0
        case .composer:
            return runtime.intersection(["php", "composer"]).count
        case .brew:
            return 0
        }
    }

    public var workspaceSecurityVulnerabilityCount: Int {
        let snapshot = try? MaintenanceSnapshotReader.load()
        let slice = selectedEcosystem == .npm ? snapshot?.slices.npm : snapshot?.slices.composer
        return slice?.counts.openVulnerabilityCount ?? 0
    }

    public var resolvedComposerHomePath: String {
        if let env = ProcessInfo.processInfo.environment["COMPOSER_HOME"], !env.isEmpty {
            return env
        }
        return FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".composer", isDirectory: true)
            .path
    }

    public var workspaceSecurityRefreshSucceeded: Bool {
        let snapshot = try? MaintenanceSnapshotReader.load()
        let slice = selectedEcosystem == .npm ? snapshot?.slices.npm : snapshot?.slices.composer
        return slice?.freshness.vulnsAt != nil
    }

    public init() {
        operationHistory = operationHistoryStore.load()
        reloadDashboard()
        reloadSetupProfiles()
    }

    public func outdatedPackage(named packageName: String) -> OutdatedPackage? {
        outdatedPackages(for: selectedEcosystem).first { $0.name == packageName }
    }

    public var operationHistoryForWorkspace: [GlobalOperationRecord] {
        operationHistory.filter { $0.ecosystem == selectedEcosystem }
    }

    public func reloadSetupProfiles() {
        setupProfiles = GlobalSetupDiscovery.profiles(for: selectedEcosystem)
        let preferred = setupProfiles.first(where: \.isAvailable)?.id ?? setupProfiles.first?.id ?? ""
        if !setupProfiles.contains(where: { $0.id == selectedSetupProfileId }) {
            selectedSetupProfileId = preferred
        }
        applySelectedSetupProfile()
    }

    public func beginWorkspaceRefresh() {
        packages = []
    }

    public func applySelectedSetupProfileFromPicker() {
        applySelectedSetupProfile()
    }

    private func applySelectedSetupProfile() {
        guard let profile = selectedSetupProfile, profile.isAvailable else { return }
        switch selectedEcosystem {
        case .npm:
            if let path = profile.globalCLIPath {
                let binDir = URL(fileURLWithPath: path).deletingLastPathComponent()
                let pairedNpm = binDir.appendingPathComponent("npm").path
                let npmPath = FileManager.default.isExecutableFile(atPath: pairedNpm) ? pairedNpm : nil
                npmAdapter = GlobalNpmProcessAdapter(
                    globalNpmPath: path,
                    npmPath: npmPath,
                    setupDir: profile.setupDir
                )
            }
        case .composer:
            if let path = profile.globalCLIPath {
                composerAdapter = GlobalComposerProcessAdapter(
                    globalComposerPath: path,
                    setupDir: profile.setupDir
                )
            }
        case .brew:
            break
        }
    }

    public func reloadDashboard() {
        rows = (try? dashboard.loadRows()) ?? []
        updateComposerInstallHint()
        let snapshot = try? MaintenanceSnapshotReader.load()
        let outdated = dashboard.runtimeOutdatedFormulae(from: snapshot)
        if !outdated.isEmpty {
            runtimeBanner = "ランタイム formula が古い: \(outdated.sorted().joined(separator: ", ")) — CozyBrew を確認"
        } else {
            runtimeBanner = nil
        }
    }

    public func refreshEcosystem(_ ecosystem: Ecosystem) async {
        isBusy = true
        defer {
            isBusy = false
            reloadDashboard()
            syncOutdatedFromSnapshot()
        }
        do {
            switch ecosystem {
            case .brew:
                break
            case .npm:
                try await MaintenanceRefreshFacade.refreshNpm(adapter: npmAdapter)
            case .composer:
                try await MaintenanceRefreshFacade.refreshComposer(adapter: composerAdapter)
            }
        } catch {
            setWorkspaceLog(maintenanceFailureMessage(error), for: ecosystem)
        }
    }

    public func refreshWorkspace() async {
        guard selectedSetupProfile?.isAvailable != false else { return }
        await refreshEcosystem(selectedEcosystem)
        await syncOutdatedFromCheck()
        await loadPackages()
    }

    private func syncOutdatedFromSnapshot() {
        let snapshot = try? MaintenanceSnapshotReader.load()
        if let names = snapshot?.slices.npm?.delta.outdatedFormulaeAdded {
            npmOutdatedPackageNames = Set(names)
            npmOutdatedPackages = names.map { OutdatedPackage(name: $0, current: nil, wanted: nil) }
        }
        if let names = snapshot?.slices.composer?.delta.outdatedFormulaeAdded {
            composerOutdatedPackageNames = Set(names)
            composerOutdatedPackages = names.map { OutdatedPackage(name: $0, current: nil, wanted: nil) }
        }
    }

    private func syncOutdatedFromCheck() async {
        do {
            switch selectedEcosystem {
            case .npm:
                let check = try await npmAdapter.runCheck()
                npmOutdatedPackages = check.packages
                npmOutdatedPackageNames = Set(check.packages.map(\.name))
            case .composer:
                let check = try await composerAdapter.runCheck()
                composerOutdatedPackages = check.packages
                composerOutdatedPackageNames = Set(check.packages.map(\.name))
            case .brew:
                break
            }
        } catch {
            syncOutdatedFromSnapshot()
        }
    }

    public func runTourRefresh() async {
        for eco in tourRecommended {
            await refreshEcosystem(eco)
        }
    }

    public func loadPackages() async {
        isBusy = true
        defer { isBusy = false }
        do {
            switch selectedEcosystem {
            case .npm:
                packages = try await npmAdapter.runList()
            case .composer:
                packages = try await composerAdapter.runList()
            case .brew:
                packages = []
            }
        } catch {
            packages = []
            setWorkspaceLog(error.localizedDescription, for: selectedEcosystem)
        }
    }

    public func upgradePackage(_ package: String) async {
        isBusy = true
        defer { isBusy = false }
        let wanted = outdatedPackages(for: selectedEcosystem).first { $0.name == package }?.wanted
        do {
            switch selectedEcosystem {
            case .npm:
                let result = try await npmAdapter.runUpgradePackage(name: package, wanted: wanted)
                setWorkspaceLog(result.combinedLog, for: .npm)
                recordOperation(kind: .upgrade, packageName: package, detail: result.combinedLog)
            case .composer:
                let result = try await composerAdapter.runUpgradePackage(name: package, wanted: wanted)
                setWorkspaceLog(result.combinedLog, for: .composer)
                recordOperation(kind: .upgrade, packageName: package, detail: result.combinedLog)
            case .brew:
                break
            }
            await refreshWorkspace()
        } catch {
            setWorkspaceLog(error.localizedDescription, for: selectedEcosystem)
        }
    }

    private func outdatedPackages(for ecosystem: Ecosystem) -> [OutdatedPackage] {
        switch ecosystem {
        case .npm:
            npmOutdatedPackages
        case .composer:
            composerOutdatedPackages
        case .brew:
            []
        }
    }

    public func uninstallPackage(_ package: String) async {
        isBusy = true
        defer { isBusy = false }
        do {
            switch selectedEcosystem {
            case .npm:
                let result = try await npmAdapter.runUninstallGlobal(name: package)
                setWorkspaceLog(result.combinedLog, for: .npm)
                recordOperation(kind: .uninstall, packageName: package, detail: result.combinedLog)
            case .composer:
                let result = try await composerAdapter.runUninstallGlobal(name: package)
                setWorkspaceLog(result.combinedLog, for: .composer)
                recordOperation(kind: .uninstall, packageName: package, detail: result.combinedLog)
            case .brew:
                break
            }
            await refreshWorkspace()
        } catch {
            setWorkspaceLog(error.localizedDescription, for: selectedEcosystem)
        }
    }

    public func runUpdateInstall(for package: String) async {
        isBusy = true
        defer { isBusy = false }
        do {
            let adapter: any NpmGlobalAdapter = npmAdapter
            if selectedEcosystem == .composer {
                _ = try await composerAdapter.runUpdate()
                let result = try await composerAdapter.runInstall()
                setWorkspaceLog(result.combinedLog, for: .composer)
            } else {
                _ = try await adapter.runUpdate()
                let result = try await adapter.runInstall()
                setWorkspaceLog(result.combinedLog, for: .npm)
            }
            _ = package
            await refreshEcosystem(selectedEcosystem)
            await loadPackages()
        } catch {
            setWorkspaceLog(error.localizedDescription, for: selectedEcosystem)
        }
    }

    public func loadSecurityDetail() async {
        do {
            switch selectedEcosystem {
            case .npm:
                let audit = try await npmAdapter.runAuditJSON()
                securityJSON = audit.rawJSON
            case .composer:
                let audit = try await composerAdapter.runAuditJSON()
                securityJSON = audit.rawJSON
            case .brew:
                securityJSON = ""
            }
        } catch {
            securityJSON = error.localizedDescription
        }
    }

    public func acknowledgeCurrent() {
        try? dashboard.acknowledge(ecosystem: selectedEcosystem)
        reloadDashboard()
    }

    public func openCozyBrewSecurity() {
        CozyBrewLinking.openSecurity()
    }

    public func openCozyBrewApp() {
        CozyBrewLinking.openCozyBrewApp()
    }

    private func recordOperation(kind: GlobalOperationRecord.Kind, packageName: String, detail: String?) {
        let trimmed = detail?.trimmingCharacters(in: .whitespacesAndNewlines)
        let detailLine = (trimmed?.isEmpty == false) ? trimmed : nil
        let record = GlobalOperationRecord(
            ecosystem: selectedEcosystem,
            kind: kind,
            packageName: packageName,
            detail: detailLine
        )
        if let updated = try? operationHistoryStore.append(record, to: operationHistory) {
            operationHistory = updated
        }
    }

    private func maintenanceFailureMessage(_ error: Error) -> String {
        let storePath = MaintenanceStorePaths.maintenanceSnapshotURL().path
        return """
        \(error.localizedDescription)

        Store: \(storePath)
        (CozyBrew と同じ App Group `group.com.s2j.maintenance` を使います。初回は空のスナップショットを作成してから merge します。)
        """
    }

    private func workspaceLogHeader(for ecosystem: Ecosystem) -> String {
        switch ecosystem {
        case .npm:
            "— S2J Global npm Setup (global-npm) —"
        case .composer:
            "— S2J Global Composer Setup (global-composer) —"
        case .brew:
            "— Homebrew —"
        }
    }

    private func setWorkspaceLog(_ text: String, for ecosystem: Ecosystem) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            workspaceLogs[ecosystem] = nil
            return
        }
        let header = workspaceLogHeader(for: ecosystem)
        if trimmed.hasPrefix(header) {
            workspaceLogs[ecosystem] = trimmed
        } else {
            workspaceLogs[ecosystem] = "\(header)\n\(trimmed)"
        }
    }

    private func updateComposerInstallHint() {
        let env = ProcessInfo.processInfo.environment["COMPOSER_HOME"]
        let home = (env?.isEmpty == false)
            ? URL(fileURLWithPath: env!, isDirectory: true)
            : FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".composer", isDirectory: true)
        let hasProject = FileManager.default.fileExists(atPath: home.appendingPathComponent("composer.json").path)
        composerNeedsInstall = !hasProject
    }
}
