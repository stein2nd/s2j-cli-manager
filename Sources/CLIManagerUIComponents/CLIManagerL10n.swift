import CLIManagerCore
import CLIManagerMaintenance
import Foundation

/// CLIManagerUIComponents 用ローカライズ文字列 (`Localizable.strings` / フレームワーク Bundle)
public enum CLIManagerL10n: Sendable {
    private static let bundle: Bundle = {
        #if SWIFT_PACKAGE
            Bundle.module
        #else
            Bundle(for: BundleLocator.self)
        #endif
    }()

    /// システムの「優先言語」と framework 内 `*.lproj` の交差から解決する (アプリ本体に ja が無くても `Localizable.strings` を参照できる)。
    private static func localizationLocale() -> Locale {
        let available = Set(bundle.localizations)
        for preference in Locale.preferredLanguages {
            let language = preference.split(separator: "-").first.map(String.init) ?? preference
            if available.contains(language) {
                return Locale(identifier: preference)
            }
        }
        let code = bundle.preferredLocalizations.first ?? "en"
        return Locale(identifier: code)
    }

    private static func tr(_ key: String, _ args: CVarArg...) -> String {
        let locale = localizationLocale()
        let format = String(
            localized: String.LocalizationValue(key),
            bundle: bundle,
            locale: locale,
            comment: ""
        )
        guard !args.isEmpty else { return format }
        return String(format: format, locale: locale, arguments: args)
    }

    // MARK: - App shell

    /// メインウィンドウ・About の正式名称
    public static var navigationTitle: String {
        tr("app.navigation_title")
    }

    /// About 本文（短い説明）
    public static var aboutMarkdown: String {
        tr("about.markdown")
    }

    /// About 本文（謝辞ボタン／生成ファイルの案内）
    public static var aboutAcknowledgementsGuidance: String {
        tr("about.acknowledgementsGuidance")
    }

    public static var tabDashboard: String {
        tr("app.tab.dashboard")
    }

    public static var tabTop: String {
        tr("app.tab.top")
    }

    public static var tabHomebrew: String {
        tr("app.tab.homebrew")
    }

    public static var tabNpm: String {
        tr("app.tab.npm")
    }

    public static var tabComposer: String {
        tr("app.tab.composer")
    }

    public static var menuAbout: String {
        tr("app.menu.about")
    }

    // MARK: - Ecosystem

    public static func ecosystemDisplayName(_ ecosystem: Ecosystem) -> String {
        switch ecosystem {
        case .brew: tr("ecosystem.brew")
        case .npm: tr("ecosystem.npm")
        case .composer: tr("ecosystem.composer")
        }
    }

    // MARK: - Dashboard

    public static var dashboardTitle: String {
        tr("dashboard.title")
    }

    public static var dashboardReload: String {
        tr("dashboard.reload")
    }

    public static var dashboardMaintenanceStoreSection: String {
        tr("dashboard.section.maintenance_store")
    }

    public static var dashboardDailyMaintenanceSection: String {
        tr("dashboard.section.daily_maintenance")
    }

    public static var dashboardTourRefresh: String {
        tr("dashboard.tour_refresh")
    }

    public static var dashboardBrewDelegation: String {
        tr("dashboard.brew_delegation")
    }

    public static var dashboardAppScope: String {
        tr("dashboard.app_scope")
    }

    public static var dashboardEcosystemSection: String {
        tr("dashboard.section.ecosystems")
    }

    public static var badgeProvisional: String {
        tr("badge.provisional")
    }

    public static var badgeNew: String {
        tr("badge.new")
    }

    public static func dashboardFreshness(_ summary: String) -> String {
        tr("dashboard.freshness", summary)
    }

    public static var openCozyBrew: String {
        tr("action.open_cozy_brew")
    }

    public static var openCozyBrewSecurity: String {
        tr("action.open_cozy_brew_security")
    }

    public static var cozyBrewMissingTitle: String {
        tr("cozy_brew.missing.title")
    }

    public static var cozyBrewMissingMessage: String {
        tr("cozy_brew.missing.message")
    }

    public static var cozyBrewMissingOpenGuide: String {
        tr("cozy_brew.missing.open_guide")
    }

    public static var cozyBrewMissingDismiss: String {
        tr("cozy_brew.missing.dismiss")
    }

    public static var refresh: String {
        tr("action.refresh")
    }

    public static var metricOutdated: String {
        tr("metric.outdated")
    }

    public static var metricWarnings: String {
        tr("metric.warnings")
    }

    public static var metricSecurity: String {
        tr("metric.security")
    }

    public static var emDash: String {
        tr("common.em_dash")
    }

    public static func dashboardUnavailable(_ reason: DashboardRowUnavailableReason) -> String {
        switch reason {
        case .noSnapshot: tr("dashboard.unavailable.no_snapshot")
        case .notFetched: tr("dashboard.unavailable.not_fetched")
        }
    }

    public static func runtimeOutdatedBanner(_ formulas: String) -> String {
        tr("banner.runtime_outdated", formulas)
    }

    // MARK: - Workspace

    public static var workspaceSetupTool: String {
        tr("workspace.setup_tool")
    }

    public static var workspaceLog: String {
        tr("workspace.log")
    }

    public static var workspaceCopyLog: String {
        tr("workspace.copy_log")
    }

    public static var workspaceCopyLogHelp: String {
        tr("workspace.copy_log.help")
    }

    public static var workspaceAcknowledge: String {
        tr("workspace.acknowledge")
    }

    public static var composerMissingProject: String {
        tr("workspace.composer.missing_project")
    }

    public static var setupUnavailable: String {
        tr("workspace.setup_unavailable")
    }

    public static var outdatedEmpty: String {
        tr("workspace.outdated_empty")
    }

    public static var packageUpdateAvailable: String {
        tr("package.update_available")
    }

    public static func versionArrow(_ installed: String, _ wanted: String) -> String {
        tr("package.version_arrow", installed, wanted)
    }

    public static var upgrade: String {
        tr("action.upgrade")
    }

    public static var uninstall: String {
        tr("action.uninstall")
    }

    public static var cancel: String {
        tr("action.cancel")
    }

    public static var confirmUpgradePackage: String {
        tr("confirm.upgrade_package")
    }

    public static var confirmUpgradeGeneric: String {
        tr("confirm.upgrade_generic")
    }

    public static var confirmUninstall: String {
        tr("confirm.uninstall_global")
    }

    public static var historyEmpty: String {
        tr("workspace.history_empty")
    }

    public static var loadAuditJSON: String {
        tr("workspace.load_audit_json")
    }

    public static var securityEmpty: String {
        tr("workspace.security_empty")
    }

    public static var auditJSONGroup: String {
        tr("workspace.audit_json_group")
    }

    public static var warningsEmpty: String {
        tr("workspace.warnings_empty")
    }

    public static var warningsCheckCozyBrew: String {
        tr("workspace.warnings_check_cozy_brew")
    }

    public static func globalNpmPath(_ path: String) -> String {
        tr("workspace.global_npm_path", path)
    }

    public static func globalNpmSetupDir(_ path: String) -> String {
        tr("workspace.global_npm_setup_dir", path)
    }

    public static var globalNpmSetupDirHelp: String {
        tr("workspace.global_npm_setup_dir.help")
    }

    public static func globalComposerPath(_ path: String) -> String {
        tr("workspace.global_composer_path", path)
    }

    public static func globalComposerSetupDir(_ path: String) -> String {
        tr("workspace.global_composer_setup_dir", path)
    }

    public static func composerHomePath(_ path: String) -> String {
        tr("workspace.composer_home", path)
    }

    public static var workspaceCatalogPlaceholder: String {
        tr("workspace.catalog_placeholder")
    }

    public static func warningsRuntimeCount(_ count: Int) -> String {
        tr("workspace.warnings.runtime_count", count)
    }

    public static var homebrewTabTitle: String {
        tr("homebrew.tab.title")
    }

    public static var homebrewTabBody: String {
        tr("homebrew.tab.body")
    }

    public static var envDetection: String {
        tr("env.detection")
    }

    public static var envVersion: String {
        tr("env.version")
    }

    public static var envConfig: String {
        tr("env.config")
    }

    public static var envPaths: String {
        tr("env.paths")
    }

    public static var envCLIData: String {
        tr("env.cli_data")
    }

    public static var envShortcuts: String {
        tr("env.shortcuts")
    }

    public static var envDetected: String {
        tr("env.detected")
    }

    public static var envNotDetected: String {
        tr("env.not_detected")
    }

    public static var envVersionHint: String {
        tr("env.version.hint")
    }

    public static var envCopyCommand: String {
        tr("env.copy_command")
    }

    public static func envInstalledCount(_ count: Int) -> String {
        tr("env.installed_count", count)
    }

    public static func envOutdatedCount(_ count: Int) -> String {
        tr("env.outdated_count", count)
    }

    public static var catalogNpmTitle: String {
        tr("catalog.npm.title")
    }

    public static var catalogComposerTitle: String {
        tr("catalog.composer.title")
    }

    public static var catalogAnonymousReadOnly: String {
        tr("catalog.anonymous_readonly")
    }

    public static var catalogOpenInBrowser: String {
        tr("catalog.open_browser")
    }

    public static var searchPlaceholder: String {
        tr("workspace.search_placeholder")
    }

    public static var installedSearchEmpty: String {
        tr("workspace.installed_search_empty")
    }

    public static var environmentLoading: String {
        tr("workspace.environment_loading")
    }

    public static var envArchitecture: String {
        tr("env.architecture")
    }

    public static var envOpenTerminalConfig: String {
        tr("env.open_terminal_config")
    }

    public static var envOpenTerminalConfigComposer: String {
        tr("env.open_terminal_config_composer")
    }

    public static var catalogLoading: String {
        tr("catalog.loading")
    }

    public static var catalogEmpty: String {
        tr("catalog.empty")
    }

    public static var catalogNpmApiNote: String {
        tr("catalog.npm_api_note")
    }

    public static var catalogNpmSearchIntro: String {
        tr("catalog.npm.search_intro")
    }

    public static var catalogNpmAuthor: String {
        tr("catalog.npm.author")
    }

    public static var catalogNpmAuthorHelp: String {
        tr("catalog.npm.author_help")
    }

    public static var catalogNpmMaintainer: String {
        tr("catalog.npm.maintainer")
    }

    public static var catalogNpmMaintainerHelp: String {
        tr("catalog.npm.maintainer_help")
    }

    public static var catalogNpmScope: String {
        tr("catalog.npm.scope")
    }

    public static var catalogNpmScopeHelp: String {
        tr("catalog.npm.scope_help")
    }

    public static var catalogNpmKeywords: String {
        tr("catalog.npm.keywords")
    }

    public static var catalogNpmKeywordsPlaceholder: String {
        tr("catalog.npm.keywords_placeholder")
    }

    public static var catalogNpmKeywordsCombine: String {
        tr("catalog.npm.keywords_combine")
    }

    public static var catalogNpmKeywordsOr: String {
        tr("catalog.npm.keywords_or")
    }

    public static var catalogNpmKeywordsAnd: String {
        tr("catalog.npm.keywords_and")
    }

    public static var catalogNpmKeywordsHelp: String {
        tr("catalog.npm.keywords_help")
    }

    public static var catalogNpmFilters: String {
        tr("catalog.npm.filters")
    }

    public static var catalogNpmFreeText: String {
        tr("catalog.npm.free_text")
    }

    public static var catalogNpmFreeTextHelp: String {
        tr("catalog.npm.free_text_help")
    }

    public static var catalogNpmQueryPreview: String {
        tr("catalog.npm.query_preview")
    }

    public static var catalogNpmSearchRun: String {
        tr("catalog.npm.search_run")
    }

    public static var catalogNpmSearchEmpty: String {
        tr("catalog.npm.search_empty")
    }

    public static var catalogNpmSearchPrompt: String {
        tr("catalog.npm.search_prompt")
    }

    public static var catalogPackagistApiNote: String {
        tr("catalog.packagist_api_note")
    }

    public static func catalogDisplayCapped(_ total: Int, _ shown: Int) -> String {
        tr("catalog.display_capped", total, shown)
    }

    public static func workspaceLogHeader(_ ecosystem: Ecosystem) -> String {
        switch ecosystem {
        case .npm: tr("workspace.log_header.npm")
        case .composer: tr("workspace.log_header.composer")
        case .brew: tr("workspace.log_header.brew")
        }
    }

    // MARK: - Sidebar sections

    public static var sidebarWarnings: String {
        tr("sidebar.warnings")
    }

    public static var sidebarEnvironment: String {
        tr("sidebar.environment")
    }

    public static var sidebarSecurity: String {
        tr("sidebar.security")
    }

    public static var sidebarInstalled: String {
        tr("sidebar.installed")
    }

    public static var sidebarOutdated: String {
        tr("sidebar.outdated")
    }

    public static var sidebarHistory: String {
        tr("sidebar.history")
    }

    public static var sidebarCatalog: String {
        tr("sidebar.catalog")
    }

    public static var sidebarInstalledPackages: String {
        tr("sidebar.group.installed_packages")
    }

    public static var sidebarCatalogPackages: String {
        tr("sidebar.catalog_packages")
    }

    // MARK: - Operation history

    public static var historyUpgrade: String {
        tr("history.kind.upgrade")
    }

    public static var historyUninstall: String {
        tr("history.kind.uninstall")
    }

    // MARK: - Maintenance store banners

    public static func maintenanceStoreFallbackBanner(storePath: String, groupID: String) -> String {
        tr("maintenance.banner.fallback", groupID, storePath)
    }

    public static var maintenanceStoreEnvOverrideBanner: String {
        tr("maintenance.banner.env_override")
    }

    public static func maintenanceContextAppGroup(storePath: String, groupID: String) -> String {
        tr("maintenance.context.app_group", storePath, groupID)
    }

    public static func maintenanceContextNonAppGroup(storePath: String, groupID: String) -> String {
        tr("maintenance.context.non_app_group", storePath, groupID)
    }

    public static var maintenanceFailureRecreateHint: String {
        tr("maintenance.failure.recreate_hint")
    }
}

private final class BundleLocator: NSObject {}
