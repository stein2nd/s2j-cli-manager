# S2J CLI Manager - CHANGELOG

## unreleased

## v0.1.5: 2026-12-31

### Changed

* **UI / About:** 本文を `CLIManagerL10n` (en/ja) に移行。謝辞ボタンと `ACKNOWLEDGEMENTS.md` の案内を About に追加 (`about.markdown` / `about.acknowledgementsGuidance`)
* **Ack:** `ack.config.json` — `pipeline.noticeLocale: ja`。生成 `ACKNOWLEDGEMENTS.md` を再生成
* **SPM:** `s2j-about-window` / `s2j-maintenance-store` / `s2j-source-list` の `main` revision を更新 (`Package.resolved`)
* 依存 (開発): `@s2j/acknowledgements` **^0.6.0**、`@s2j/oss-notice` **^0.1.1**、`@s2j/docs-linter` **^1.0.44**

### Docs

* About L10n / `noticeLocale` / Ack 依存 — [`dependency_updates.md`](docs/dependency_updates.md)、[`design_spec.md`](docs/design_spec.md)、[`architecture.md`](docs/architecture.md)、[`ux_flows_spec.md`](docs/ux_flows_spec.md)、[`status.md`](docs/status.md)、[`spec.md`](docs/spec.md)、[`README.md`](README.md)

### Fixed

* `CLIManagerAbout.swift`: SwiftLint `trailing_newline`

## v0.1.4: 2026-12-20

### Added

* **CI:** `swift-test.yml`: `build-release` ジョブ (`CLIManagerApp.app` artifact。Cozy Brew 同型)
* **ツール (Cozy Brew 同型):** `swift-deps.sh`、`lint-periphery.sh`、**`build-index-for-periphery.sh`**、`release-commit-lib.sh` / `refresh-committed-xcodeproj.sh` / `check-release-working-tree.sh`
* **Ack 開発:** `trace-ack-sbom.mjs` ほか — npm `ack:trace-sbom*` / `ack:syft-*` / `ack:compare-syft-variants`
* **npm:** `release:refresh-xcodeproj`、`release:check-commit-paths`、`ack:init`、`swift:pin-diff`、`lint:build-index-for-periphery`
* **バージョン:** `sync-package-lock-version.mjs` — `version:sync` / `version:check` が `package-lock.json` ルートバージョンを追随 (Syft / Ack)

### Changed

* **SPM:** `s2j-maintenance-store` を **v0.0.4** (`efd7322`) に更新 (`Package.resolved`)
* **Periphery:** `lint:periphery` は `lint-periphery.sh` のみ。Index 用 `xcodebuild` は **`lint:swift` 内の `lint:build-index-for-periphery`** に集約 (S2J 各リポ同型)
* **リリース / ビルド:** `release-milestones.sh`、`install-applications.sh` (`xcode:generate` / `refresh-committed-xcodeproj`、`CODE_SIGNING_ALLOWED` 転送)、`spm-pin-diff.sh`
* **LICENSE:** GPL テンプレートの著作権プレースホルダを、著者名に置換
* **Docs:** [`dependency_updates.md`](docs/dependency_updates.md) ほか — スクリプト、CI、Periphery 手順を反映

### Fixed

* `swift-deps.sh`: 外部 `.package` なしリポ向け `check` / `install` (Maintenance Store 横展開)
* `install-applications.sh`: `CODE_SIGNING_ALLOWED` 未設定時、macOS 標準 bash v3.2 + `set -u` で `build:release*` が失敗する問題 (空配列の `xcodebuild` 引数展開を廃止)

## v0.1.3: 2026-12-16

### Changed

* **SPM:** `s2j-maintenance-store` を revision 固定から **`branch: main` 追従** に変更 (`Package.swift` / `project.yml` / `Package.resolved`)。Cozy Brew と同一 revision の同期方針は [dependency_updates.md](docs/dependency_updates.md) を参照。
* **ビルド:** `ack.config.json` — `pipeline.engine: oss-notice`、`noticeProductNameRef` (`xcodegen-display-name`)、`xcode.appPath`、fork Syft (`tools.syftPath` / `syft.extraArgs`)。`onot.yaml` を macOS app プリセットに合わせて更新。
* **開発:** `project.yml` — `options.defaultConfig: Release`、`REGISTER_APP_GROUPS: YES` (App Group の Xcode 推奨)。`lint:maintenance-app-group` が `project.pbxproj` の `REGISTER_APP_GROUPS` も検証。
* 依存: `@s2j/acknowledgements` **^0.5.2**、`@s2j/oss-notice` **^0.0.6**、`@s2j/docs-linter` **^1.0.40**。

### Added

* ビルド: `npm run ack:generate:intermediate` — Ack 生成の中間成果物を保持 (`--keep-intermediate`)。
* ビルド: `scripts/sync-ack-host-from-package.mjs` — `noticeProductNameRef` 対応、Components 表のホスト行照合を強化。

### Docs

* SPM `main` 追従、Ack / 署名、`swift:ncu` フローなど実装に合わせ [docs/](docs/) を更新 (`dependency_updates.md`、`status.md`、`spec.md` ほか)。

## v0.1.2: 2026-12-05

* **リリース:** `release:build-distribution` / `release:package-zip` / `release:upload-github-asset` — タグ付き GitHub Release に配布 zip (`S2J-CLI-Manager-<version>-macOS.zip`) を添付する手順を [dependency_updates.md](docs/dependency_updates.md) に明記

### Added

* Tests: `CLIManagerUITests` — macOS XCUITest 起動・メインウィンドウスモーク (`TEST_TARGET_NAME: CLIManagerApp`、Scheme `CLIManagerApp` の Test に登録。CI 未組込み、Cozy Brew 同型)。
* ビルド: `scripts/sync-ack-host-from-package.mjs` — `npm run ack:generate` 後に `ACKNOWLEDGEMENTS.md` Components 表のホスト行 Version を `package.json` `version` に同期 (`ack.config.json` `pipeline.noticeProductName`)。

### Changed

* **開発:** `project.yml` を [S2J Cozy Brew](https://github.com/stein2nd/s2j-cozy-brew) に合わせ — プロジェクト共通 Build Settings (`LOCALIZATION_PREFERS_STRING_CATALOGS`、`ENABLE_USER_SCRIPT_SANDBOXING`、`STRING_CATALOG_GENERATE_SYMBOLS`、`DEAD_CODE_STRIPPING` 等)、UITests で `ENABLE_MODULE_VERIFIER: NO` (Xcode「Update to recommended settings」の差分低減)。
* Docs: [dependency_updates.md](docs/dependency_updates.md) にバージョン正本、`ack:generate` 後のホスト行同期を追記。README の Xcode バッジを **27.2+** に更新。

## v0.1.1: 2026-12-04

### Added

* App: `CLIManagerApp/Assets.xcassets/AppIcon.appiconset` (マスタ `Resources/AppIcon-source.png`)。
* UI: S2J Cozy Brew 未検出時のアラート (本文 L10n、**インストール手順を開く** → [s2j-cozy-brew#installation](https://github.com/stein2nd/s2j-cozy-brew#installation))。
* Tests: `CozyBrewLinkingTests` (インストールパス優先順・未インストール時の起動失敗)。
* Docs: ルート [README.md](README.md) を現行機能・[S2J Cozy Brew](https://github.com/stein2nd/s2j-cozy-brew) との役割分担に合わせて整備。

### Changed

* **ブランディング:** UI 正式名称を **S2J CLI Manager** に統一 (`CFBundleDisplayName`、`app.navigation_title`、メインウィンドウ、About、メニュー、ダッシュボード/Maintenance 文言)。[`docs/design_spec.md`](docs/design_spec.md) §2。
* **Cozy Brew 連携:** `CozyBrewLinking` — `com.s2j.CozyBrew` の Bundle ID 解決、`/Applications/S2J Cozy Brew.app` (旧 `CozyBrew.app` フォールバック)。未検出時は起動せず `AppModel` がアラート表示。
* 品質: `verify-single-instance-policy.sh` を `CLIManagerL10n.navigationTitle` に追随。`verify-maintenance-app-group.sh` の .app 検索に `S2J Cozy Brew.app` を追加。

### Fixed

* ビルド: `scripts/install-applications.sh` ほかシェルスクリプトに実行権限がなく `npm run install:applications:*` が失敗する問題。

## v0.1.0: 2026-12-04

### Added

* UI: `Sources/CLIManagerUIComponents/Resources/{en,ja}.lproj/Localizable.strings` と `CLIManagerL10n` (CozyBrew と同様。アプリケーション UI 文言をインラインから移行)。
* UI: `SourceListCountBadgeFormat` — S2J Source List 件数バッジのコンパクト表示 (10,000未満は通常表記、以上は `478K` / `1.2M` 等)。
* 品質: `npm run lint:single-instance-policy` (`LSMultipleInstancesProhibited` + `SingleInstanceLaunchGuard` ソース契約)。

### Changed

* `docs/`: ワークスペース・シェル契約 [workspace_shell_spec.md](docs/workspace_shell_spec.md) を追加。`ux_flows_spec` / `architecture` / `status` 等をプロトコル指向 UI、ルートナビゲーション、Catalog (npmjs/Packagist)、Homebrew タブ=CozyBrew 起動に同期。
* SPM: `S2JMaintenanceStore` を **`s2j-maintenance-store`** `v0.0.1` (`ee037e15…`) に切り替え (`s2j-cozy-brew` 経由を廃止)。
* `Sources/CLIManagerUI` を **`CLIManagerUIComponents`** にリネーム (CozyBrew の `CozyBrewUIComponents` に合わせたモジュール名、Bundle ID)。
* UI: **Catalog** ページバー (`CatalogPageRangeBar`) を `LazyVGrid` (`WorkspaceSharedUI`) に変更 — 件数バッジ付きチップの行折り返しを安定化 (Cozy Brew と同実装)。
* UI: サイドバー **Packages** バッジを `CatalogPageRange` 件数の合計にそろえ、極端に大きいときはコンパクト表記 (Packagist 全件ロード後もページチップ合計と一致)。
* UI: `MainWorkspaceShell` — 詳細ペインの検索バー表示条件とレイアウトを整理 (`WorkspacePackageSearchBar`)。
* App: 単一プロセス・単一メイン `Window` ([xcode-common-specs COMMON_SPEC.md §2–3](https://github.com/stein2nd/xcode-common-specs/blob/main/docs/COMMON_SPEC.md))。
* `docs/`: Catalog バッジ・ページバー折り返し、`SourceListCountBadgeFormat`、シェル実装状況を `design_spec` / `workspace_shell_spec` §6.5 / `architecture` / `status` に反映。

### Fixed

* CI: `project.yml` の `S2JMaintenanceStore` を兄弟リポ `../s2j-cozy-brew` から **SPM revision pin** に変更 (`swift-quality` の `xcodegen` 失敗を解消)。
* UI: Composer **Catalog > Packages** でサイドバー件数が `9999` で頭打ちになり、ページチップ合計と乖離していた問題を解消。
* ローカライズ: macOS **優先する言語** に追随 (`CLIManagerL10n` の locale 解決、`CFBundleLocalizations` / `CFBundleAllowMixedLocalizations`) — Cozy Brew と同型。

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
* App Group: `CLIManagerApp.entitlements` に `group.com.s2j.maintenance`。フォールバック時はダッシュボード／ワークスペースに警告。`docs/apple-developer-app-group-setup.md`、`scripts/verify-maintenance-app-group.sh`。

### Changed

* `docs/`: ワークスペースログ (§4.3)、Composer PATH 補完、Store bootstrap / App Group を `ux_flows_spec`・`maintenance-store-npm-composer-decision`、`models_spec`、`status` 等に同期。
* Maintenance: merge 失敗時のワークスペースログに Store 絶対パスと App Group 案内を付与 (`maintenanceFailureMessage`)。

* Upgrade 確認ダイアログ文言を npm / Composer の単体 upgrade に合わせて更新。
