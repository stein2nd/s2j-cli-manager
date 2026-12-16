# S2J CLI Manager — 製品・実装メモ

> **状態:** 草案 (`docs/`)。包括正本は [SPEC.md](SPEC.md) (責務 §0)。本メモは P フェーズの作業用サマリ。  
> **前提:** [TERMS.md](TERMS.md)、[maintenance-store-npm-composer-decision.md](maintenance-store-npm-composer-decision.md)、[cozybrew-issues-21-22-implementation-memo.md](cozybrew-issues-21-22-implementation-memo.md)。

---

## 1. 製品の位置付け `{@cli-manager-implementation-memo:s1}`

| 項目 | 内容 |
| --- | --- |
| 名称 | **S2J CLI Manager** (`s2j-cli-manager`) |
| 役割 | **Global Package Setup 系 CLUI** の **macOS GUI フロントエンド** (npm / Composer。将来 Python / Ruby 等) |
| 非目的 | Homebrew の正本操作 (→ [S2J CozyBrew](https://github.com/stein2nd/s2j-cozy-brew)) |
| バックエンド | 既存 CLI を **再実装せず** 子プロセスで呼ぶ ([global-npm-setup](https://github.com/stein2nd/global-npm-setup)、[global-composer-setup](https://github.com/stein2nd/global-composer-setup)) |
| UI 参照 | CozyBrew: 一覧 → 詳細 → 確認付き操作 → ログストリーム |

### 1.1. S2J 系アプリケーションの役割 `{@cli-manager-implementation-memo:s1-1}`

```
S2J CozyBrew     … Homebrew (formula / cask)、brew doctor、brew vulns
S2J CLI Manager  … global-npm、global-composer (+ audit)、メンテナンス・ダッシュボード横断
```

* **ダッシュボード:** エコシステム **別行** (brew / npm / Composer)。脆弱性件数は **合算しない**。
* **巡回 (日次):** 推奨順は brew → npm → Composer ([decision §6.2](maintenance-store-npm-composer-decision.md))。**brew に問題があっても npm Refresh はブロックしない** (brew 行を強調 + ランタイム誘導)。
* **ランタイムが古い:** Homebrew 管理の `node` / `php` / `composer` outdated → **CozyBrew を開く** 誘導 ([decision §7](maintenance-store-npm-composer-decision.md))。

---

## 2. アーキテクチャー (Clean Architecture 部分借用) `{@cli-manager-implementation-memo:s2}`

```mermaid
flowchart TD
  UI[SwiftUI Presentation\nDashboard / Package List / Audit]
  APP[Application Layer\nRefresh / Update / Audit Use Cases]
  DOM[Domain coordinators]
  AD_N[NpmGlobalAdapter]
  AD_C[ComposerGlobalAdapter]
  AD_R[MaintenanceSnapshotReader]
  UI --> APP --> DOM
  DOM --> AD_N & AD_C & AD_R
```

| 層 | 責務 |
| --- | --- |
| **Presentation** | ダッシュボード、CozyBrew 型の汎用 GUI、確認ダイアログ、進行ログ |
| **Application** | 日次メンテナンス Refresh、update、audit オーケストレーション |
| **Domain (v1)** | `NpmMaintenanceCoordinator` / `ComposerMaintenanceCoordinator` (単一 merge の組み立て)。汎用 `PackageManager` 等は **P3以降** |
| **Adapter (v1)** | `NpmGlobalAdapter`、`ComposerGlobalAdapter`、`MaintenanceSnapshotReader` (Store Public) |

**触らない:** overlay マージ、ncu/CCU 引数 — 各 CLUI 正本に任せる。

---

## 3. メンテナンス状態 (S2J Maintenance Store) `{@cli-manager-implementation-memo:s3}`

正本: CozyBrew `maintenance-sharing-spec.md` + [maintenance-store-npm-composer-decision.md](maintenance-store-npm-composer-decision.md)。

| ファイル | CLI Manager |
| --- | --- |
| `maintenance-snapshot.json` | **読取:** `slices.brew`。**書込:** `slices.npm` / `slices.composer` のみ (`mergeComposerOrNpmSlice`、v1は **Refresh ごとに merge 一度**) |
| `user-state.json` | **R/W:** `acknowledgments.npm` / `acknowledgments.composer` ([TERMS.md](TERMS.md)) |

* **初回 / 欠落時:** `MaintenanceStoreBootstrap` + `MaintenanceRefreshFacade` ([decision §1.1](maintenance-store-npm-composer-decision.md))
* App Group: `group.com.s2j.maintenance` (`CLIManagerApp.entitlements` — CozyBrew と同一)
* SPM: `S2JMaintenanceStore` ([s2j-maintenance-store](https://github.com/stein2nd/s2j-maintenance-store)、**`main` 追従** — CozyBrew と `Package.resolved` を同期)
* **canonical / provisional:** [responsibility-boundaries.md](responsibility-boundaries.md) R6

---

## 4. ダッシュボード (v1想定) `{@cli-manager-implementation-memo:s4}`

| 行 | データ源 | アクション |
| --- | --- | --- |
| Homebrew | `slices.brew` | CozyBrew 起動 / URL ([decision §6.1](maintenance-store-npm-composer-decision.md): Outdated / Warnings / Security の3つ) |
| npm global | `slices.npm` + Refresh | アプリケーション内 Outdated / Security (audit) |
| Composer global | `slices.composer` 同上 | 同上 |

* Outdated / Security (audit) / 最終の確認時刻
* 新規: `delta` + `user-state` fingerprint 比較

**毎日メンテナンス ≠ 毎日フル update:** Refresh で鮮度・監査を見る。update は確認後。

---

## 5. GUI 操作画面 (CozyBrew 踏襲) `{@cli-manager-implementation-memo:s5}`

UI の骨格・プロトコル契約は [workspace_shell_spec.md](workspace_shell_spec.md) です。画面フローは [ux_flows_spec.md](ux_flows_spec.md) です。

| 操作 | npm | Composer |
| --- | --- | --- |
| 一覧 | `global-npm list` | `global-composer list` |
| 鮮度 | `global-npm check` | `global-composer check` |
| 制約更新 | `global-npm update` | `global-composer update` |
| 反映 | `global-npm install` | `global-composer install` |
| 監査 | `npm audit` | `composer audit` (`COMPOSER_HOME`) |

---

## 6. 環境検出 `{@cli-manager-implementation-memo:s6}`

Adapter は検出した **実行ファイルパス** と、必要なら **補完 PATH** で子プロセスを起動します。

| 検出対象 | 用途 |
| --- | --- |
| `global-npm` / `global-composer` | Adapter 起動 (`GlobalSetupDiscovery`、Composer は `~/.composer/vendor/bin` 等) |
| `node` / `php` / `composer` | ランタイム。**GUI 起動時** Composer CLUI は `NodeGlobalNpmDiscovery` / `PhpExecutableDiscovery` で `bin` を PATH 先頭に。`slices.brew` outdated で CozyBrew 誘導 ([global-composer-adapter-implementation-memo.md §2](global-composer-adapter-implementation-memo.md)、[decision §7](maintenance-store-npm-composer-decision.md)) |
| `slices.brew` outdated 名 | ランタイム formula (v1は `node` / `php` / `composer` **完全一致**、Cask 無視) |

---

## 7. 実装フェーズ (P0– P5・正本) `{@cli-manager-implementation-memo:s7}`

CozyBrew 側の作業項目は [cozybrew-issues-21-22-implementation-memo.md §連携チェックリスト](cozybrew-issues-21-22-implementation-memo.md) (P 番号は共有しない)。

| 段階 | 内容 |
| --- | --- |
| **P0** | Xcode ひな型、`MaintenanceSnapshotReader`、ダッシュボード (Homebrew 行3項目)、CozyBrew リンク |
| **P1** | npm Adapter + `slices.npm` 単一 merge ([global-npm-adapter-implementation-memo.md](global-npm-adapter-implementation-memo.md)) |
| **P2** | Composer Adapter + `slices.composer` ([global-composer-adapter-implementation-memo.md](global-composer-adapter-implementation-memo.md)) |
| **P3** | CozyBrew 型 Upgrade フロー、Security 詳細画面。**中期:** `EcosystemWorkspaceProviding`、ルートタブ ([workspace_shell_spec.md §9](workspace_shell_spec.md)) |
| **P4** | `user-state` acknowledgment、巡回 UX |
| **P5** | staleness (provisional)、**CLI → CozyBrew URL のみ** ([decision §6.3](maintenance-store-npm-composer-decision.md)) |

---

## 8. 関連リポジトリ `{@cli-manager-implementation-memo:s8}`

| リポジトリ | 役割 |
| --- | --- |
| [global-npm-setup](https://github.com/stein2nd/global-npm-setup) | `@s2j/global-npm` / `global-npm` |
| [global-composer-setup](https://github.com/stein2nd/global-composer-setup) | `stein2nd/global-composer` / `global-composer` |
| [s2j-cozy-brew](https://github.com/stein2nd/s2j-cozy-brew) | Homebrew GUI |
| [s2j-maintenance-store](https://github.com/stein2nd/s2j-maintenance-store) | 共有 `S2JMaintenanceStore` |
