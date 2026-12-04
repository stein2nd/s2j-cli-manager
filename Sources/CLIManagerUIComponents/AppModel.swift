import CLIManagerAdapters
import CLIManagerCore
import CLIManagerMaintenance
import Foundation
import Observation
import S2JMaintenanceStore

/// アプリ全体の状態とメンテナンス・ワークスペース操作を司するメインモデル。
@MainActor
@Observable
public final class AppModel {
    /// ダッシュボードのエコシステム行一覧。
    public var rows: [DashboardEcosystemRow] = []
    /// ワークスペースに表示するグローバルパッケージ一覧。
    public var packages: [GlobalPackageRow] = []
    /// npm の Outdated パッケージ詳細。
    public var npmOutdatedPackages: [OutdatedPackage] = []
    /// Composer の Outdated パッケージ詳細。
    public var composerOutdatedPackages: [OutdatedPackage] = []
    /// npm の Outdated パッケージ名集合。
    public var npmOutdatedPackageNames: Set<String> = []
    /// Composer の Outdated パッケージ名集合。
    public var composerOutdatedPackageNames: Set<String> = []

    /// 選択中エコシステムに応じた Outdated パッケージ名集合。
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

    /// App Group 未使用など、Maintenance Store の配置に関する警告 (nil = App Group 利用中)。
    public var maintenanceStoreBanner: String? {
        MaintenanceStoreStatus.localizedUserFacingBanner()
    }

    /// バックグラウンド処理実行中かどうか。
    public var isBusy = false
    /// S2J Cozy Brew が見つからず起動できなかったときに表示するアラート。
    public var showsCozyBrewMissingAlert = false
    /// ワークスペースで選択中のエコシステム。
    public var selectedEcosystem: Ecosystem = .npm
    /// Homebrew ランタイムの更新が必要な場合のバナー文言。
    public var runtimeBanner: String?
    /// セキュリティペインに表示する audit JSON 文字列。
    public var securityJSON: String = ""
    /// ツアー Refresh の推奨エコシステム順。
    public var tourRecommended: [Ecosystem] = [.brew, .npm, .composer]
    /// COMPOSER_HOME に composer.json が無い場合に true。
    public var composerNeedsInstall = false
    /// 検出されたグローバルセットアッププロファイル一覧。
    public var setupProfiles: [GlobalSetupProfile] = []
    /// ピッカーで選択中のセットアッププロファイル ID。
    public var selectedSetupProfileId: String = ""
    /// グローバル操作の履歴レコード。
    public var operationHistory: [GlobalOperationRecord] = []
    /// npm Environment ペイン用スナップショット。
    public var npmEnvironmentSnapshot: NpmEnvironmentSnapshot?
    /// npm Catalog — レジストリ検索 API の直近結果。
    public var npmCatalogPackages: [NpmCatalogPackage] = []
    public var npmCatalogIsLoading = false
    public var npmCatalogError: String?
    /// npm Catalog の qualifier 入力フォーム状態。
    public var npmCatalogSearchQuery = NpmRegistrySearchQuery()
    /// Composer Environment ペイン用スナップショット。
    public var composerEnvironmentSnapshot: ComposerEnvironmentSnapshot?
    /// Composer Catalog — Packagist `packages/list.json` または検索 API。
    public var composerCatalogPackages: [NpmCatalogPackage] = []
    public var composerCatalogIsLoading = false
    public var composerCatalogError: String?
    private var composerCatalogHasFullList = false

    private let dashboard = MaintenanceDashboardService()
    private let operationHistoryStore = GlobalOperationHistoryStore()
    private var npmAdapter: any NpmGlobalAdapter = GlobalNpmProcessAdapter()
    private var composerAdapter: any ComposerGlobalAdapter = GlobalComposerProcessAdapter()

    /// 選択 ID に対応するセットアッププロファイル。
    public var selectedSetupProfile: GlobalSetupProfile? {
        setupProfiles.first { $0.id == selectedSetupProfileId }
    }

    /// 選択中エコシステム向けのランタイム警告件数。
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

    /// 選択中エコシステムの未解決脆弱性件数。
    public var workspaceSecurityVulnerabilityCount: Int {
        let snapshot = try? MaintenanceSnapshotReader.load()
        let slice = selectedEcosystem == .npm ? snapshot?.slices.npm : snapshot?.slices.composer
        return slice?.counts.openVulnerabilityCount ?? 0
    }

    /// 環境変数またはデフォルトから解決した COMPOSER_HOME パス。
    public var resolvedComposerHomePath: String {
        if let env = ProcessInfo.processInfo.environment["COMPOSER_HOME"], !env.isEmpty {
            return env
        }
        return FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".composer", isDirectory: true)
            .path
    }

    /// 脆弱性情報の最終 Refresh が成功しているか。
    public var workspaceSecurityRefreshSucceeded: Bool {
        let snapshot = try? MaintenanceSnapshotReader.load()
        let slice = selectedEcosystem == .npm ? snapshot?.slices.npm : snapshot?.slices.composer
        return slice?.freshness.vulnsAt != nil
    }

    /// 履歴とダッシュボードの初回読み込みを行う。
    public init() {
        operationHistory = operationHistoryStore.load()
        reloadDashboard()
        reloadSetupProfiles()
    }

    /// 指定名の Outdated パッケージ情報を返す。
    public func outdatedPackage(named packageName: String) -> OutdatedPackage? {
        outdatedPackages(for: selectedEcosystem).first { $0.name == packageName }
    }

    /// 選択中エコシステムに限定した操作履歴。
    public var operationHistoryForWorkspace: [GlobalOperationRecord] {
        operationHistory.filter { $0.ecosystem == selectedEcosystem }
    }

    /// エコシステムに合わせてセットアッププロファイルを再検出し適用する。
    public func reloadSetupProfiles() {
        setupProfiles = GlobalSetupDiscovery.profiles(for: selectedEcosystem)
        let preferred = setupProfiles.first(where: \.isAvailable)?.id ?? setupProfiles.first?.id ?? ""
        if !setupProfiles.contains(where: { $0.id == selectedSetupProfileId }) {
            selectedSetupProfileId = preferred
        }
        applySelectedSetupProfile()
    }

    /// エコシステム切替時にパッケージ一覧を空にして再読込を促す。
    public func beginWorkspaceRefresh() {
        packages = []
    }

    /// ピッカー変更後にアダプターへ選択プロファイルを反映する。
    public func applySelectedSetupProfileFromPicker() {
        applySelectedSetupProfile()
    }

    /// 選択プロファイルの CLI パスで npm / Composer アダプターを構成する。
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

    /// Maintenance Store からダッシュボード行とランタイムバナーを更新する。
    public func reloadDashboard() {
        rows = (try? dashboard.loadRows()) ?? []
        updateComposerInstallHint()
        let snapshot = try? MaintenanceSnapshotReader.load()
        let outdated = dashboard.runtimeOutdatedFormulae(from: snapshot)
        if !outdated.isEmpty {
            runtimeBanner = CLIManagerL10n.runtimeOutdatedBanner(outdated.sorted().joined(separator: ", "))
        } else {
            runtimeBanner = nil
        }
    }

    /// 指定エコシステムのメンテナンス Refresh を実行する。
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

    /// 選択エコシステムの Refresh・Outdated 同期・パッケージ一覧読込を行う。
    public func refreshWorkspace() async {
        guard selectedSetupProfile?.isAvailable != false else { return }
        await refreshEcosystem(selectedEcosystem)
        await syncOutdatedFromCheck()
        await loadPackages()
    }

    /// スナップショットの delta から Outdated 名一覧を復元する。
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

    /// CLI の check 出力から Outdated 一覧を取得し、失敗時はスナップショットにフォールバックする。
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

    /// 推奨順に各エコシステムの Refresh を連続実行する。
    public func runTourRefresh() async {
        for eco in tourRecommended {
            await refreshEcosystem(eco)
        }
    }

    /// 選択エコシステムのグローバルパッケージ一覧を読み込む。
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

    /// 指定パッケージをグローバル Upgrade し履歴とワークスペースを更新する。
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

    /// エコシステム別の Outdated パッケージ配列を返す。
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

    /// 指定パッケージをグローバルからアンインストールする。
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

    /// global セットアップの update / install を実行する。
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

    /// audit JSON を読み込みセキュリティ表示用文字列を更新する。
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

    /// 選択エコシステムの Maintenance 状態を確認済みにする。
    public func acknowledgeCurrent() {
        try? dashboard.acknowledge(ecosystem: selectedEcosystem)
        reloadDashboard()
    }

    /// CozyBrew の Security 画面を開く。
    public func openCozyBrewSecurity() {
        CozyBrewLinking.openSecurity()
    }

    /// S2J Cozy Brew を開く。未インストール時は `showsCozyBrewMissingAlert` を立てる。
    public func openCozyBrewApp() {
        if CozyBrewLinking.openCozyBrewApp() {
            showsCozyBrewMissingAlert = false
        } else {
            showsCozyBrewMissingAlert = true
        }
    }

    /// S2J Cozy Brew の GitHub インストール手順を開く。
    public func openCozyBrewInstallGuide() {
        CozyBrewLinking.openInstallGuide()
    }

    /// Catalog セクション選択時の遅延処理。
    public func noteCatalogSectionOpened() async {
        switch selectedEcosystem {
        case .composer:
            await refreshComposerCatalogIfNeeded()
        case .npm, .brew:
            break
        }
    }

    /// Environment ペイン用の環境スナップショットを再取得する。
    public func loadEnvironmentSnapshot() async {
        switch selectedEcosystem {
        case .npm:
            npmEnvironmentSnapshot = await NpmEnvironmentProbe.capture(profile: selectedSetupProfile)
        case .composer:
            composerEnvironmentSnapshot = await ComposerEnvironmentProbe.capture(profile: selectedSetupProfile)
        case .brew:
            break
        }
    }

    /// npm ワークスペース Warnings ペイン用の行（CozyBrew ボタンは出さない）。
    public var workspaceWarningLines: [String] {
        var lines: [String] = []
        if selectedSetupProfile?.isAvailable == false {
            lines.append(CLIManagerL10n.setupUnavailable)
        }
        if let banner = runtimeBanner, selectedEcosystem == .npm || selectedEcosystem == .composer {
            lines.append(banner)
        }
        return lines
    }

    /// npm Catalog — qualifier フォームから `/-/v1/search` を実行する。
    public func runNpmCatalogRegistrySearch() async {
        guard selectedEcosystem == .npm else { return }
        guard let text = npmCatalogSearchQuery.assembledSearchText() else {
            npmCatalogError = CLIManagerL10n.catalogNpmSearchEmpty
            return
        }
        npmCatalogIsLoading = true
        defer { npmCatalogIsLoading = false }
        do {
            npmCatalogPackages = try await NpmRegistryClient.search(text: text, size: 100)
            npmCatalogError = nil
        } catch {
            npmCatalogError = error.localizedDescription
        }
    }

    /// Packagist 全パッケージ名（約 48 万件）を一度取得し、バケットはローカル絞り込み。
    public func refreshComposerCatalogIfNeeded() async {
        guard selectedEcosystem == .composer, !composerCatalogHasFullList else { return }
        composerCatalogIsLoading = true
        defer { composerCatalogIsLoading = false }
        do {
            composerCatalogPackages = try await PackagistClient.fetchAllPackageNames()
            composerCatalogHasFullList = true
            composerCatalogError = nil
        } catch {
            composerCatalogError = error.localizedDescription
        }
    }

    public func searchComposerCatalog(query: String) async {
        guard selectedEcosystem == .composer else { return }
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            if !composerCatalogHasFullList {
                await refreshComposerCatalogIfNeeded()
            }
            return
        }
        composerCatalogIsLoading = true
        defer { composerCatalogIsLoading = false }
        do {
            composerCatalogPackages = try await PackagistClient.search(text: trimmed, size: 50)
            composerCatalogError = nil
        } catch {
            composerCatalogError = error.localizedDescription
        }
    }

    public func composerCatalogCount(for range: CatalogPageRange) -> Int {
        composerCatalogPackages.filter { range.matches(packageName: $0.name) }.count
    }

    /// サイドバー Catalog バッジ用（カタログページチップ件数の合計と一致させる）。
    public var workspaceCatalogBadgeCount: Int {
        switch selectedEcosystem {
        case .npm:
            npmCatalogPackages.count
        case .composer:
            composerCatalogSidebarBadgeCount
        case .brew:
            0
        }
    }

    private var composerCatalogSidebarBadgeCount: Int {
        guard !composerCatalogPackages.isEmpty else { return 0 }
        return CatalogPageRange.allCases.reduce(0) { total, range in
            total + composerCatalogCount(for: range)
        }
    }

    /// 環境ブロック用のセットアップディレクトリ環境変数名。
    public func setupDirectoryLabel(ecosystem: Ecosystem) -> String {
        switch ecosystem {
        case .npm: "GLOBAL_NPM_SETUP_DIR"
        case .composer: "GLOBAL_COMPOSER_SETUP_DIR"
        case .brew: "HOMEBREW_PREFIX"
        }
    }

    /// Environment Shortcuts 用の代表コマンド文字列。
    public func terminalConfigCommand(for ecosystem: Ecosystem) -> String {
        switch ecosystem {
        case .npm: "global-npm config"
        case .composer: "global-composer config"
        case .brew: "brew config"
        }
    }

    /// 操作履歴にレコードを追記して永続化する。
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

    /// メンテナンス失敗時にユーザー向けログ文を組み立てる。
    private func maintenanceFailureMessage(_ error: Error) -> String {
        """
        \(error.localizedDescription)

        \(MaintenanceStoreStatus.localizedMaintenanceContextSuffix())
        \(CLIManagerL10n.maintenanceFailureRecreateHint)
        """
    }

    /// エコシステム別のワークスペースログ見出し行を返す。
    private func workspaceLogHeader(for ecosystem: Ecosystem) -> String {
        CLIManagerL10n.workspaceLogHeader(ecosystem)
    }

    /// エコシステム別ワークスペースログに見出し付きで保存する。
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

    /// COMPOSER_HOME に composer.json があるか調べインストール促進フラグを更新する。
    private func updateComposerInstallHint() {
        let env = ProcessInfo.processInfo.environment["COMPOSER_HOME"]
        let home = (env?.isEmpty == false)
            ? URL(fileURLWithPath: env!, isDirectory: true)
            : FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".composer", isDirectory: true)
        let hasProject = FileManager.default.fileExists(atPath: home.appendingPathComponent("composer.json").path)
        composerNeedsInstall = !hasProject
    }
}
