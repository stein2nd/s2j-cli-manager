# S2J CLI Manager — ポーティング個別仕様書 (Swift Package + App Target 方針)

> **仕様の細分化:** 本ドキュメントは包括版です。日常の参照は [specs.md](specs.md) を起点に各 spec を読む構成を推奨します。

## はじめに `{@spec:s-h001}`

* 本ドキュメントでは、Swift アプリケーション **S2J CLI Manager** の専用仕様を定義します。
* 設計は [COMMON_SPEC.md](https://github.com/stein2nd/xcode-common-specs/blob/main/docs/COMMON_SPEC.md) に準拠します。
* Maintenance Store 契約は [s2j-maintenance-store `docs/`](https://github.com/stein2nd/s2j-maintenance-store/tree/main/docs) が正本です。brew 仕様は [S2J CozyBrew `docs/`](https://github.com/stein2nd/s2j-cozy-brew/tree/main/docs) (CLI Manager は friend 消費側)。

---

## 0. 責務境界 (不変) `{@spec:s0}`

[responsibility-boundaries.md](responsibility-boundaries.md) と同一です。

| # | 仕様文 |
| --- | --- |
| R1 | Homebrew の `brew` 実行、Upgrade の正本は **S2J CozyBrew** とし、S2J CLI Manager は `slices.brew` を **読取専用** で表示する。 |
| R2 | グローバル npm / Composer の鮮度・更新の正本は **`global-npm` / `global-composer` CLUI** とし、CLI Manager は **再実装せず** 子プロセスで呼ぶ。 |
| R3 | `npm audit` / `composer audit` の canonical 結果は CLI Manager が取得し **`slices.npm` / `slices.composer` にのみ** 書く。`brew vulns` は CozyBrew のみ。 |
| R4 | ダッシュボードの脆弱性、Outdated 件数は **エコシステム別行** とし、**合算バッジにしない**。 |
| R5 | `maintenance-snapshot.json` の merge 権限は **スライス単位** (brew = CozyBrew、npm / Composer = CLI Manager)。Bundle ID ガードに従う。 |
| R6 | staleness プローブは **CLI Manager 専用** とし、表示は **provisional** ラベルで canonical と区別する。 |
| R7 | 「新規発生」のユーザー基準は **`user-state.json` の acknowledged + fingerprint** とし、起動時刻 (last access) は使わない。 |

---

## 1. プロジェクト概要 `{@spec:s1}`

詳細は [overview.md](overview.md)。要約:

* **名称:** S2J CLI Manager (`s2j-cli-manager`)
* **目的:** [global-npm-setup](https://github.com/stein2nd/global-npm-setup) / [global-composer-setup](https://github.com/stein2nd/global-composer-setup) の CLUI を macOS SwiftUI GUI で操作する。
* **非目的:** Homebrew 正本操作 (→ S2J CozyBrew)
* **対応 OS (想定):** macOS v15.0以上
* **設計の核:** Package と App Target の分離、**Adapter 薄層**、ワークスペース・シェル ([workspace_shell_spec.md](workspace_shell_spec.md))、CozyBrew 型 UX ([ux_flows_spec.md](ux_flows_spec.md))

---

## 2. 要件ゴール `{@spec:s2}`

### 2.1. 機能要件 `{@spec:s2-1}`

* 横断 **ダッシュボード** (brew / npm / Composer 別行)。Homebrew 行は Store 読取のみ。
* **npm:** `global-npm` + `npm audit` → `slices.npm` への **単一 merge** ([maintenance-store-npm-composer-decision.md](maintenance-store-npm-composer-decision.md))。
* **Composer:** `global-composer` + `composer audit` (`COMPOSER_HOME`) → `slices.composer` 同上。
* **GUI:** 一覧 → 詳細 → 確認付き update / install → ワークスペースログ (エコシステム別、[ux_flows_spec.md §4.3](ux_flows_spec.md))。
* **S2J 共通 UI:** Source List、About Window (CozyBrew と同系)。

### 2.2. 非機能要件 `{@spec:s2-2}`

* CLUI の overlay / ncu / CCU ロジックを **再実装しない**。
* 実機での global install 全自動 CI は範囲外 (パーサー Golden と merge 検証はリポジトリ内)。
* App Group `group.com.s2j.maintenance` で CozyBrew と JSON 共有。
* ローカライズ・アクセシビリティは COMMON_SPEC に準拠 (実装は P3以降)。

---

## 3. 準拠仕様 `{@spec:s3}`

技術スタック、開発ルール、ローカライズ、コーディング、デザイン、テスト方針はいずれも [COMMON_SPEC.md](https://github.com/stein2nd/xcode-common-specs/blob/main/docs/COMMON_SPEC.md) に準拠します。製品差分は [design_spec.md](design_spec.md)。

---

## 4. 個別要件 `{@spec:s4}`

### 4.1. モジュール分割 `{@spec:s4-1}`

正本: [architecture.md](architecture.md)。

* **CLIManagerApp** — Entitlements (App Group)、`com.s2j.CLIManager`、バンドル資産。
* **Swift Package (案)** — Core / Adapters / Maintenance (Coordinator) / UIComponents。
* **外部 SPM** — `S2JMaintenanceStore` ([s2j-maintenance-store](https://github.com/stein2nd/s2j-maintenance-store) pin)、`s2j-source-list`、`s2j-about-window`。

### 4.2. Adapter 契約 `{@spec:s4-2}`

| Adapter | 正本 |
| --- | --- |
| `NpmGlobalAdapter` | [global-npm-adapter-implementation-memo.md](global-npm-adapter-implementation-memo.md)、[architecture.md §2.2](architecture.md) |
| `ComposerGlobalAdapter` | [global-composer-adapter-implementation-memo.md](global-composer-adapter-implementation-memo.md)、[architecture.md §2.3](architecture.md) |
| `MaintenanceSnapshotReader` | [cozybrew-issues-21-22-implementation-memo.md](cozybrew-issues-21-22-implementation-memo.md) |

共通: 検出、環境変数、子プロセスストリーム、終了コードマップ、Golden パース。

### 4.3. Maintenance Store (npm / Composer) `{@spec:s4-3}`

* v1: Refresh ごとに `mergeComposerOrNpmSlice` **一度**。`transform` 内で outdated + audit を同時に書く。
* JSON 形は CozyBrew v1.1.0互換の `BrewMaintenanceSlice` マッピング。中期で専用スライス型。
* user-state: `acknowledgments.npm` / `acknowledgments.composer` は v1 **単一 fingerprint**。
* UX: 巡回順 brew → npm → Composer (**ブロックしない**)。Custom URL は CLI Manager → CozyBrew のみ (v1)。

詳細: [maintenance-store-npm-composer-decision.md](maintenance-store-npm-composer-decision.md)、[maintenance-sharing-spec.md](https://github.com/stein2nd/s2j-maintenance-store/blob/main/docs/maintenance-sharing-spec.md)。

### 4.4. モデル (DTO) `{@spec:s4-4}`

[models_spec.md](models_spec.md) — `GlobalPackageRow`、`NpmCheckResult` / `ComposerCheckResult`、`AuditSummary`、`DashboardEcosystemRow`。

### 4.5. ワークスペース・シェル `{@spec:s4-5}`

[workspace_shell_spec.md](workspace_shell_spec.md) — ルート・ナビゲーション、シェル固定手順、`EcosystemWorkspaceProviding`、Catalog (npmjs / Packagist)、Homebrew タブは CozyBrew 起動のみ。

### 4.6. UX フロー `{@spec:s4-6}`

[ux_flows_spec.md](ux_flows_spec.md) — ダッシュボード、ワークスペース操作、逆輸入部品、現行実装との差分。

---

## 5. デザイン `{@spec:s5}`

[design_spec.md](design_spec.md) を正本とします。CozyBrew とアイコン・メタファを混同しません。ラベルは [TERMS.md](TERMS.md) (npm / Composer 行に **Warnings なし**)。

---

## 6. テスト戦略 `{@spec:s6}`

* **単体:** Adapter パーサー (list / check テキスト)、audit JSON フィクスチャ。
* **結合:** `S2J_MAINTENANCE_STORE_ROOT` 下的 merge 後 JSON ([global-npm-adapter-implementation-memo.md §7](global-npm-adapter-implementation-memo.md))。
* **UI:** P3以降 — スナップショット / XCUITest (CozyBrew [testing_spec.md](https://github.com/stein2nd/s2j-cozy-brew/blob/main/docs/testing_spec.md) を参考)。
* **範囲外:** 実機での長時間 `npm install -g` / `composer global` の CI 常時実行。

---

## 7. CI / CD `{@spec:s7}`

| ワークフロー | 内容 |
| --- | --- |
| `docs-lint.yml` | `npm run lint:docs` (全 `docs/**/*.md`) |
| `swift-quality.yml` | `version:check`、`lint:swift` (アプリケーション実装後) |

バージョン同期: `npm run version:sync` / `version:check` ([package.json](../package.json))。手順は [dependency_updates.md](dependency_updates.md)。`swift-test.yml` は P0完了時に整備します。

---

## 8. 開発スケジュール (製品フェーズ) `{@spec:s8}`

正本: [cli-manager-implementation-memo.md §7](cli-manager-implementation-memo.md)、[status.md](status.md)。

| 段階 | 内容 |
| --- | --- |
| **P0** | Xcode、`MaintenanceSnapshotReader`、Homebrew 行、CozyBrew リンク |
| **P1** | npm Adapter、単一 merge |
| **P2** | Composer Adapter |
| **P3** | CozyBrew 型 GUI、Security 詳細 |
| **P4** | user-state、巡回 UX |
| **P5** | provisional、CozyBrew URL |

**文書フェーズ (2026-12):** [specs.md](specs.md) 配下と本 `spec.md` は実装と同期中。本体 v1骨子は [status.md](status.md) P0– P5参照。

---

## 9. 開発上のチェックリスト (短縮) `{@spec:s9}`

* [ ] `Package.swift` ターゲット定義
* [x] `S2JMaintenanceStore` SPM 依存 + App Group
* [x] `NpmGlobalAdapter` / `ComposerGlobalAdapter`
* [x] `EcosystemMaintenanceCoordinator` + `MaintenanceStoreBootstrap` (単一 merge)
* [ ] ダッシュボード (brew / npm / Composer 行)
* [ ] CozyBrew 逆輸入 UI (PackageRow / InstallFlow / Overlay)
* [ ] `user-state` acknowledgment
* [ ] `s2j-cozy-brew://` 起動
* [ ] `docs-lint` / `lint:swift` 緑 (ローカル、CI)

---

## 11. 実装状況サマリー `{@spec:s11}`

一覧と完了条件は [status.md](status.md) (`{@status:s-features}` / `{@status:s100}`) が正本です。

**2026-11-29時点:**

* ✅ 仕様細分化 (`specs.md`、`overview` / `architecture` / `models` / `ux` / `design`、Adapter メモ、Store decision)
* ✅ Docs Linter CI
* ❌ Swift ソース (空の `Package.swift` ひな型のみ)
* ❌ P0– P5アプリケーション機能

CozyBrew 側 Maintenance Store `#21` / `#22` は v1.1.0で提供済み。CLI Manager は friend 参加を **P0** から順次実装します。

---

## 12. Backlog `{@spec:s12}`

[status.md §進行中の focus](status.md) と同期します。

| 優先 | initiative |
| --- | --- |
| 1 | **P0** — Xcode + Store 読取 + Homebrew ダッシュボード行 |
| 2 | SPM: `S2JMaintenanceStore` revision pin |
| 3 | **P1** / **P2** — Adapters + merge |
| 4a | global-npm `check` / `list` `--format json` + `upgrade` / `remove` — **CLI Manager 追随済み** (v2.4.0+) |
| 4b | global-Composer JSON + 単体 CLUI — **CLI Manager 追随済み** (v1.2.0+、[#7](https://github.com/stein2nd/global-composer-setup/issues/7)) |
| 5 | Store 中期: `NpmMaintenanceSlice` / 軸 merge API (CozyBrew 先行) |
| 6 | `scripts/swift-deps.sh` (CozyBrew 同型)、Release マイルストーン |
| 7 | `swift-test.yml` |

---

## Appendix A: 仕様ファイル対応表 `{@spec:s-appendix-a}`

| トピック | 細分化 spec |
| --- | --- |
| 存在理由、ゴール | [overview.md](overview.md) |
| Adapter、モジュール | [architecture.md](architecture.md) |
| DTO | [models_spec.md](models_spec.md) |
| 画面、フロー | [ux_flows_spec.md](ux_flows_spec.md) |
| ビジュアル | [design_spec.md](design_spec.md) |
| Store 決定 | [maintenance-store-npm-composer-decision.md](maintenance-store-npm-composer-decision.md) |
| 進捗 | [status.md](status.md) |

---

## Appendix B: 開発上の留意点 (短文) `{@spec:s-appendix-b}`

* `brew` を canonical として呼ばない (R1)。
* merge は npm / Composer 各 **一度** (ディスク原子的)。
* `node` / `php` / `composer` formula は v1 **名前一致**、Cask 無視 ([decision §7](maintenance-store-npm-composer-decision.md))。
* CozyBrew UI の **コピー & ペースト** より、状態機械とラベル規約の一致を優先 ([ux_flows_spec.md §2](ux_flows_spec.md))。
