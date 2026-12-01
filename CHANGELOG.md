# S2J CLI Manager - CHANGELOG

## unreleased

### Fixed

* CI: `project.yml` の `S2JMaintenanceStore` を兄弟リポ `../s2j-cozy-brew` から **SPM revision pin** に変更 (`swift-quality` の `xcodegen` 失敗を解消)。

## v0.0.1: 2026-12-01

### Added

* npm: `global-npm` **v2.4.0+** 向け Adapter — `check` / `list` は `--format json` (`schemaVersion: 1`) 優先、旧 CLUI はフォールバック。
* npm: GUI の単体 **Upgrade** / **Uninstall** を `global-npm upgrade` / `remove` に接続 (manifest 整合)。
* UI: Cozy Brew 型パッケージ行 — **Update Available** バッジ、`v{current} → v{wanted}`、Upgrade は `.borderedProminent`。
* UI: **History** — `GlobalOperationHistoryStore` (`~/Library/Application Support/S2JCLIManager/operation-history.json`)。Upgrade / Uninstall 成功時に記録。
* UI: ワークスペース「ログ」に **コピー** ボタン (npm / Composer 共通。表示中タブのログのみ)。
* Composer: `global-composer` **v1.2.0+** 向け Adapter — `check` / `list` JSON 優先、`upgrade` / `remove` CLUI。
* 共通: JSON ラッパー検証を `CluiJson` に集約 (npm / Composer 共用)。
* Maintenance: `MaintenanceStoreBootstrap` / `MaintenanceRefreshFacade` — 空スナップショット作成と merge リトライ。

### Fixed

* Composer: Finder 起動時に `global-composer list` が exit `127` となり npm の Installed が残る問題 — Node / php、`composer` の `bin` を PATH に補完し、エコシステム切替時に一覧をクリア。
* UI: ワークスペース「ログ」を npm / Composer **別保持** にし、行頭に `global-npm` / `global-composer` の出自ヘッダーを付与 (タブ切替で他方のログを表示しない)。
* Maintenance: Refresh 時の `maintenance-snapshot.json` doesn't exist — App Group Entitlements 追加、初回 bootstrap、失敗時リトライ。

### Changed

* `docs/`: ワークスペースログ (§4.3)、Composer PATH 補完、Store bootstrap / App Group を `ux_flows_spec`・`maintenance-store-npm-composer-decision`、`models_spec`、`status` 等に同期。
* Maintenance: merge 失敗時のワークスペースログに Store 絶対パスと App Group 案内を付与 (`maintenanceFailureMessage`)。

* Upgrade 確認ダイアログ文言を npm / Composer の単体 upgrade に合わせて更新。
