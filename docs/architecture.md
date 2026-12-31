# S2J CLI Manager — コード構造と責務

## 1. モジュール分割 (推奨) `{@architecture:s1}`

* **CLIManagerApp (App Target)**

  * 目的:
    * アプリケーション固有のリソース (`Info.plist`、Entitlements、App Group `group.com.s2j.maintenance`、メニュー、署名、バンドル資産) を管理します。
    * **単一プロセス** (`LSMultipleInstancesProhibited` + `SingleInstanceLaunchGuard`) と **単一メイン `Window`** (About / 設定は別シーン可)。[COMMON_SPEC.md](https://github.com/stein2nd/xcode-common-specs/blob/main/docs/COMMON_SPEC.md) §2–3。
  * 依存:
    * `s2j-cli-manager` (Swift Package のライブラリ製品) と外部 S2J パッケージ群です。

* **s2j-cli-manager (Swift Package)**

  * ライブラリ製品:
    * `CLIManagerCore` (library): 型定義、`ProcessRunner`、`GlobalOperationHistoryStore`、エラー
    * `CLIManagerAdapters` (library): `NpmGlobalAdapter` / `ComposerGlobalAdapter`、CLUI パーサー、PATH 補完
    * `CLIManagerMaintenance` (library): メンテナンス Coordinator、Store bootstrap、ダッシュボード行、CozyBrew 深リンク
    * `CLIManagerUIComponents` (library): ダッシュボード・ワークスペース、Source List 橋渡し、L10n
  * 目的:
    * npm / Composer の global 運用と Maintenance 共有を UI から扱うロジックを閉じます。

* **外部依存パッケージ**

  * `s2j-maintenance-store` — スナップショット DTO、`MaintenanceSnapshotReader`、Merger SPI (`S2JMaintenanceStore`)
  * `s2j-source-list` — サイドバー
  * `s2j-about-window` — About ウィンドウ

* **触らない境界**

  * 全 Adapter: `package.json` / `composer.json` の range 計算、overlay ファイルの直接編集は行いません。
  * CLI Manager: `brew` 子プロセス、`mergeBrewAxis` は **CozyBrew** の責務です。
  * Store SPI: `brew` スライスの上書きは行いません (読取 + `npm` / `composer` merge のみ)。

* **依存関係の更新**

  * npm (`@s2j/docs-linter`) と SPM (上記3パッケージ) の手順は [dependency_updates.md](dependency_updates.md) にまとめています。
  * S2J の SPM 依存3件はいずれも **`branch: main` 追従** (実 revision は `Package.resolved`。CozyBrew と同期)。確認・入れ直しは [`scripts/swift-deps.sh`](../scripts/swift-deps.sh)([dependency_updates.md §`swift-deps.sh`](dependency_updates.md#scriptsswift-depssh-dependency_updatess-swift-deps))。
  * ローカル Swift lint: `npm run lint:swift` (`xcode:generate` → SwiftLint / SwiftFormat / [`lint-periphery.sh`](../scripts/lint-periphery.sh)。Periphery は `exclude_targets: S2JMaintenanceStore`。CI は `swift-quality.yml`)。
  * 配布・リリース: `npm run release:*` → [`release-milestones.sh`](../scripts/release-milestones.sh) + [`release-commit-lib.sh`](../scripts/release-commit-lib.sh) ([dependency_updates.md §release-milestones](dependency_updates.md#release-milestonessh-dependency_updatess-release-milestones))。
  * ローカライズ: `CLIManagerL10n` + `Resources/{en,ja}.lproj/Localizable.strings`。macOS **優先する言語** (`Locale.preferredLanguages`) + `CFBundleLocalizations` (`en`,`ja`) + framework 内 locale 解決 (Cozy Brew 同型)。詳細は [design_spec.md §3.1](design_spec.md)。

---

## 2. 主要コンポーネント (ディレクトリ構造) `{@architecture:s2}`

```
`s2j-cli-manager`/
├─ LICENSE
├─ README.md
├─ Package.swift  # Swift Package 定義
├─ Package.resolved  # 依存関係解決結果
├─ package.json
├─ project.yml  # XcodeGen 正本
├┬─ docs/  # ドキュメント類
│├─ apple-developer-app-group-setup.md
│├─ architecture.md
│├─ cli-manager-implementation-memo.md
│├─ cozybrew-issues-21-22-implementation-memo.md
│├─ dependency_updates.md
│├─ design_spec.md
│├─ global-composer-adapter-implementation-memo.md
│├─ global-npm-adapter-implementation-memo.md
│├─ maintenance-store-npm-composer-decision.md
│├─ models_spec.md
│├─ overview.md
│├─ responsibility-boundaries.md
│├─ spec.md
│├─ specs.md
│├─ status.md
│├─ TERMS.md
│├─ ux_flows_spec.md
│├─ workspace_shell_spec.md
│└─ README.md
├┬─ scripts/
│├─ apply-heading-tags.py
│├─ sync-app-version.mjs
│└─ verify-maintenance-app-group.sh
├┬─ s2j-cli-manager.xcodeproj  # Xcode プロジェクト (XcodeGen で生成)
│├─ project.pbxproj
│└┬─ project.xcworkspace/
│　├─ contents.xcworkspacedata
│　├── xcuserdata/
│　└┬─ xcshareddata/
│　　├─ WorkspaceSettings.xcsettings
│　　├┬─ swiftpm/
│　　│├─ Package.resolved
│　　│└─ configuration/
│　　└┬─ xcschemes/
│　　　└─ CLIManagerApp.xcscheme
├┬─ CLIManagerApp/  # アプリケーション・ターゲット (`CLIManager.app`)
│├─ CLIManagerApp.entitlements  # App Group
│├─ CLIManagerApp.swift
│├─ CLIManagerAbout.swift
│├─ Info.plist
│├┬─ Resources/
│　├─ AppIcon-source.png  # AppIcon マスター (1024×1024)
│　├─ ACKNOWLEDGEMENTS.md
│　└─ LICENSE.txt
│└┬─ Assets.xcassets/
│　├┬─ AppIcon.appiconset/  # Dock / About
│　│├─ icon-{16,32,…,1024}.png
│　│└─ Contents.json
│　└─ Contents.json
├┬─ Sources/  # Swift Package ソースコード
│├┬─ CLIManagerAdapters/
││├─ CLIOutputSanitizer.swift
││├─ CluiJson.swift
││├─ ComposerCheckParser.swift
││├─ ComposerGlobalAdapter.swift
││├─ ComposerListParser.swift
││├─ GlobalSetupDiscovery.swift
││├─ NodeGlobalNpmDiscovery.swift
││├─ NpmCheckParser.swift
││├─ NpmGlobalAdapter.swift
││├─ NpmListParser.swift
││└─ PhpExecutableDiscovery.swift
│├┬─ CLIManagerCore/
││├─ CLIManagerError.swift
││├─ Ecosystem.swift
││├─ GlobalOperationHistoryStore.swift
││├─ GlobalOperationRecord.swift
││├─ GlobalPackageRow.swift
││├─ GlobalSetupProfile.swift
││└─ ProcessRunner.swift
│├┬─ CLIManagerMaintenance/
││├─ CozyBrewLinking.swift
││├─ DashboardEcosystemRow.swift
││├─ EcosystemMaintenanceCoordinator.swift
││├─ MaintenanceDashboardService.swift
││├─ MaintenanceRefreshFacade.swift
││├─ MaintenanceStoreBootstrap.swift
││└─ MaintenanceStoreStatus.swift
│└┬─ CLIManagerUIComponents/
│　├─ Resources/  # en/ja Localizable.strings
│　├─ AppModel.swift
│　├─ CLIManagerAboutView.swift
│　├─ CLIManagerL10n.swift
│　├─ CLIManagerSourceListSidebar.swift
│　├─ DashboardView.swift
│　├─ GlobalOperationRecord+Display.swift
│　├─ MaintenanceStoreStatus+Localized.swift
│　└─ WorkspaceView.swift
└┬─ Tests/
　├─ CLIManagerAdaptersTests/
　├─ CLIManagerCoreTests/
　├─ CLIManagerMaintenanceTests/
　└─ Fixtures/
```

**依存パッケージ** (Package.swift で定義)

* `s2j-about-window` — About ウィンドウ (GitHub から取得)
* `s2j-source-list` — サイドバー (GitHub から取得)
* `s2j-maintenance-store` — Maintenance Store (**`branch: main` 追従**、実 revision は `Package.resolved`)

---

## 3. コンポーネント責務の概要 `{@architecture:s3}`

### 3.1. Adapter 層 — 共通契約 `{@architecture:s3-1}`

正本の詳細は [global-npm-adapter-implementation-memo.md](global-npm-adapter-implementation-memo.md) / [global-composer-adapter-implementation-memo.md](global-composer-adapter-implementation-memo.md)。ここでは **共通契約** を固定します。

| 責務 | 説明 |
| --- | --- |
| **検出** | 対象 CLI が PATH にあるか。失敗時は診断用メッセージ |
| **環境** | setup 用変数を明示 (`GLOBAL_*_SETUP_DIR`)。Composer は `$SETUP_DIR` と `$COMPOSER_HOME` を分離 |
| **子プロセス** | 引数配列、作業ディレクトリ、stdout / stderr ストリーム |
| **終了コード** | 黙殺せずドメインエラーにマップ |
| **パース** | v1はテキスト + Golden。将来 CLUI の `--format json` に差し替え可能な境界 |
| **監査** | CLUI 外コマンド (`npm audit` / `composer audit`) を Adapter が担当 |

#### NpmGlobalAdapter `{@architecture:s-npmglobaladapter}`

| API (案) | CLUI / 外部 |
| --- | --- |
| `runList` | `global-npm list` |
| `runCheck` | `global-npm check` |
| `runUpdate` | `global-npm update` |
| `runInstall` | `global-npm install` |
| `runAuditJSON` | `npm audit --json` @ `$SETUP_DIR` |

#### ComposerGlobalAdapter `{@architecture:s-composerglobaladapter}`

`vendor` 不整合時は audit をスキップし UI で install 誘導 ([decision §5](maintenance-store-npm-composer-decision.md))。

**GUI PATH:** `global-composer` は `env node` shebang。`GlobalComposerProcessAdapter` は `NodeGlobalNpmDiscovery` と `PhpExecutableDiscovery` で子プロセス環境を補完します。

| API (案) | CLUI / 外部 |
| --- | --- |
| `runList` | `global-composer list` (先頭行から `COMPOSER_HOME`) |
| `runCheck` | `global-composer check` |
| `runUpdate` / `runInstall` | 同名サブコマンド |
| `runAuditJSON` | `composer --working-dir="$COMPOSER_HOME" audit --format=json` |

#### Maintenance Refresh / Store `{@architecture:s-maintenance-refresh-store}`

| 責務 | API |
| --- | --- |
| 読取のみ | `MaintenanceSnapshotReader.load()` → `slices.brew` |
| 書込 | `MaintenanceRefreshFacade` → `EcosystemMaintenanceCoordinator` → `mergeComposerOrNpmSlice` (SPI) |
| 初回 bootstrap | `MaintenanceStoreBootstrap.ensureStoreReady` / 失敗時 `recreateSnapshotIfNeeded` |

### 3.2. Domain / Application `{@architecture:s3-2}`

v1は、汎用 `PackageManager` プロトコルは **導入しません** ([cli-manager-implementation-memo.md](cli-manager-implementation-memo.md))。

| コンポーネント | 責務 |
| --- | --- |
| **EcosystemMaintenanceCoordinator** | check + audit → transform → **単一 merge** (`.npm` / `.composer`) |
| **RefreshUseCase** | 日次メンテナンス: 推奨順 brew 確認 → npm → Composer (**ブロックしない**) |
| **RuntimeGuard** | `slices.brew` の `node` / `php` / `composer` outdated → CozyBrew 誘導 |

### 3.3. CLIManagerUIComponents (Presentation) `{@architecture:s3-3}`

* **ルート・ナビゲーション + シェル:** [workspace_shell_spec.md](workspace_shell_spec.md) — TOP / Homebrew / npm / Composer、固定手順 §4。
* **ダッシュボード:** `DashboardView` — TOP タブ相当、エコシステム別行。
* **ワークスペース:** `MainWorkspaceShell` + `EcosystemWorkspaceProviding` (`WorkspaceSharedUI` / `WorkspacePanes`)。旧 `WorkspaceView` は TOP 経路を除きシェルに移行済み。
* **サイドバー:** `CLIManagerSourceListAdapter` / `S2J Source List` (CozyBrew 同型)。
* Pane 詳細: [ux_flows_spec.md](ux_flows_spec.md)、逆輸入コンポーネント表 §2。

### 3.4. About Window `{@architecture:s3-4}`

* [S2J About Window](https://github.com/stein2nd/s2j-about-window) の `AboutView` を SwiftUI で表示します (`CLIManagerAboutView` / `CLIManagerApp` → `CLIManagerAbout`)。
* About 上部の **Markdown** は `CLIManagerAbout.markdown` → `CLIManagerL10n.aboutMarkdown` と `aboutAcknowledgementsGuidance` を連結 (en/ja)。英語固定のインライン文は使いません。
* **License** / **Acknowledgements** はバンドル `LICENSE.txt` と `ACKNOWLEDGEMENTS.md` をアプリケーション内表示します。後者は `ack:generate` の出力 (`pipeline.noticeLocale` 等は [ack.config.json](../ack.config.json) 参照) をそのまま載せ、About 本文でユーザーに案内します。

### 3.5. CLIManager App Target `{@architecture:s3-5}`

* **責務**
  * App Group Entitlements、環境設定、メニュー、コード署名を管理します。
  * Maintenance JSON は CozyBrew と **同一 App Group** で共有します ([apple-developer-app-group-setup.md](apple-developer-app-group-setup.md))。
  * Homebrew 操作は行わず、**Homebrew ルートタブ** と `CozyBrewLinking` 経由で CozyBrew 起動、`s2j-cozy-brew://` を送信します。

---

## 4. ワークスペース・シェル (プロトコル指向 UI) `{@architecture:s4}`

**正本:** [workspace_shell_spec.md](workspace_shell_spec.md)。

| 層 | 責務 |
| --- | --- |
| **シェル** | ルートタブ、サイドバー選択、`onSelect` → `pane` の **順序固定** |
| **Provider** | `EcosystemWorkspaceProviding` (npm / Composer / 将来 CLUI) |
| **Pane** | Warnings / Environment / … — プロトコルまたは Provider 内の `@ViewBuilder` |
| **状態** | `AppModel` + `WorkspaceContext` |

実装移行: `WorkspaceView` の `switch workspaceSection` を `provider.pane(for:context:)` に段階置換 ([workspace_shell_spec.md §9](workspace_shell_spec.md))。
