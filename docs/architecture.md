# S2J CLI Manager — コード構造と責務

## 1. モジュール分割 (推奨) `{@architecture:s1}`

### 1.1. CLIManagerApp (App Target) `{@architecture:s1-1}`

* **目的:** Info.plist、Entitlements (App Group)、メニュー、署名、バンドル資産。
* **依存:** 将来の SPM ライブラリ製品 + `S2JMaintenanceStore` (CozyBrew リポ pin) + `s2j-source-list` + `s2j-about-window`。

### 1.2. Swift Package (案: P0以降で具体化) `{@architecture:s1-2}`

現状 `Package.swift` は空です。ひな型は [project.yml](../project.yml) と [status.md §SPM](status.md) を参照してください。

| ターゲット (案) | 責務 |
| --- | --- |
| **CLIManagerCore** | 型、エラー、`ProcessResult` |
| **CLIManagerAdapters** | `NpmGlobalAdapter`、`ComposerGlobalAdapter`、パーサー |
| **CLIManagerMaintenance** | Coordinator (`NpmMaintenanceCoordinator` 等)、merge 組み立て |
| **CLIManagerUIComponents** | CozyBrew 逆輸入パターンの SwiftUI ([ux_flows_spec.md §2](ux_flows_spec.md)) |

### 1.3. 触らない境界 `{@architecture:s1-3}`

| モジュール | 非責務 |
| --- | --- |
| 全 Adapter | `package.json` / `composer.json` の range 計算、overlay ファイルの直接編集 |
| CLI Manager | `brew` 子プロセス、`mergeBrewAxis` |
| Store SPI | brew スライスの上書き |

---

## 2. Adapter 層 — 各 Adapter が備えるべきもの `{@architecture:s2}`

正本の詳細は [global-npm-adapter-implementation-memo.md](global-npm-adapter-implementation-memo.md) / [global-composer-adapter-implementation-memo.md](global-composer-adapter-implementation-memo.md)。ここでは **共通契約** を固定します。

### 2.1. 共通責務 (npm / Composer) `{@architecture:s2-1}`

| 責務 | 説明 |
| --- | --- |
| **検出** | 対象 CLI が PATH にあるか。失敗時は診断用メッセージ (インストールは v1スコープ外可) |
| **環境** | setup 用変数を明示 (`GLOBAL_*_SETUP_DIR`)。Composer は `$SETUP_DIR` と `$COMPOSER_HOME` を分離 |
| **子プロセス** | 引数配列、作業ディレクトリ、stdout / stderr ストリーム |
| **終了コード** | 黙殺せずドメインエラーにマップ |
| **パース** | v1はテキスト + Golden。将来 CLUI の `--format json` に差し替え可能な境界 |
| **監査** | CLUI 外コマンド (`npm audit` / `composer audit`) を Adapter が担当 |

### 2.2. NpmGlobalAdapter `{@architecture:s2-2}`

| API (案) | CLUI / 外部 |
| --- | --- |
| `runList` | `global-npm list` |
| `runCheck` | `global-npm check` |
| `runUpdate` | `global-npm update` |
| `runInstall` | `global-npm install` |
| `runAuditJSON` | `npm audit --json` @ `$SETUP_DIR` |

### 2.3. ComposerGlobalAdapter `{@architecture:s2-3}`

`vendor` 不整合時は audit をスキップし UI で install 誘導 ([decision §5](maintenance-store-npm-composer-decision.md))。

**GUI PATH:** `global-composer` は `env node` shebang。`GlobalComposerProcessAdapter` は `NodeGlobalNpmDiscovery.nodeBinaryDirectoriesForProcessEnvironment()` と `PhpExecutableDiscovery` で子プロセス環境を補完する。

| API (案) | CLUI / 外部 |
| --- | --- |
| `runList` | `global-composer list` (先頭行から `COMPOSER_HOME`) |
| `runCheck` | `global-composer check` |
| `runUpdate` / `runInstall` | 同名サブコマンド |
| `runAuditJSON` | `composer --working-dir="$COMPOSER_HOME" audit --format=json` |

### 2.4. Maintenance Refresh / Store `{@architecture:s2-4}`

| 責務 | API |
| --- | --- |
| 読取のみ | `MaintenanceSnapshotReader.load()` → `slices.brew` |
| 書込 | `MaintenanceRefreshFacade` → `EcosystemMaintenanceCoordinator` → `mergeComposerOrNpmSlice` (SPI) |
| 初回 bootstrap | `MaintenanceStoreBootstrap.ensureStoreReady` / 失敗時 `recreateSnapshotIfNeeded` |

---

## 3. Domain / Application `{@architecture:s3}`

v1は、汎用 `PackageManager` プロトコルは **導入しません** ([cli-manager-implementation-memo.md](cli-manager-implementation-memo.md))。

| コンポーネント | 責務 |
| --- | --- |
| **EcosystemMaintenanceCoordinator** | check + audit → transform → **単一 merge** (`.npm` / `.composer`) |
| **RefreshUseCase** | 日次メンテナンス: 推奨順 brew 確認 → npm → Composer (**ブロックしない**) |
| **RuntimeGuard** | `slices.brew` の `node` / `php` / `composer` outdated → CozyBrew 誘導 |

---

## 4. Presentation `{@architecture:s4}`

* **DashboardView:** エコシステム別行 ([overview §2.1](overview.md))。
* **EcosystemWorkspace:** npm または Composer 用の MainWindow 相当 (Source List セクション)。
* 詳細・操作 UI は [ux_flows_spec.md](ux_flows_spec.md) の逆輸入表に従う。

---

## 5. 依存関係 `{@architecture:s5}`

npm (`@s2j/docs-linter`) と SPM pin 手順は将来 `dependency_updates.md` に昇格します。

| 依存 | 用途 |
| --- | --- |
| `S2JMaintenanceStore` | スナップショット DTO、Reader、Merger SPI |
| `s2j-source-list` | サイドバー (Installed / Outdated / Security 等) |
| `s2j-about-window` | About / License / Acknowledgements |

---

## 6. ディレクトリ (目標) `{@architecture:s6}`

実装の正確なツリーは初回 P0マージ時に本章を更新します。

```
s2j-cli-manager/
├─ docs/           # 本 spec 群
├─ CLIManagerApp/  # App Target (P0)
├─ Sources/        # SPM (P0+)
├─ Tests/
├─ Package.swift
└─ project.yml
```
