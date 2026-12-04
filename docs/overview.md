# S2J CLI Manager — プロジェクト概要

## 1. プロジェクト概要 `{@overview:s1}`

ユーザー層は、グローバル npm / Composer パッケージの **鮮度・更新・監査** をターミナルに頼りたくない開発者を想定します。Homebrew 行は **読取専用** で、ランタイム formula が古いときは CozyBrew に誘導します ([TERMS.md](TERMS.md)、[responsibility-boundaries.md](responsibility-boundaries.md))。

| 項目 | 内容 |
| --- | --- |
| **名称** | S2J CLI Manager |
| **リポジトリ** | `s2j-cli-manager` |
| **目的** | [global-npm-setup](https://github.com/stein2nd/global-npm-setup) / [global-composer-setup](https://github.com/stein2nd/global-composer-setup) 等の **Global Package Setup CLUI** を、**macOS 向け SwiftUI GUI** で操作する |
| **非目的** | Homebrew の実行、Upgrade の正本 ([S2J CozyBrew](https://github.com/stein2nd/s2j-cozy-brew)) |
| **対応 OS (想定)** | macOS v15.0以上 ([COMMON_SPEC](https://github.com/stein2nd/xcode-common-specs/blob/main/docs/COMMON_SPEC.md) に準拠) |

設計方針の核:

* **CLUI を再実装しない** — overlay、`ncu` / CCU 引数は各 setup 正本に任せる。
* **Adapter 薄層** — 子プロセス、パース、環境変数、`MaintenanceSnapshotMerger` への merge。
* **CozyBrew 型 UX の再利用** — ルート・ナビゲーション + ワークスペース・シェル ([workspace_shell_spec.md](workspace_shell_spec.md))。一覧 → 確認 → ログ ([ux_flows_spec.md §4.3](ux_flows_spec.md))。
* **Homebrew GUI** — 本アプリケーションでは **S2J Cozy Brew を起動** するのみ (Cakebrew 等は対象外)。

---

## 2. 要件ゴール `{@overview:s2}`

### 2.1. 機能要件 (プロダクトゴール) `{@overview:s2-1}`

詳細 UX は [ux_flows_spec.md](ux_flows_spec.md)。実装状況は [status.md](status.md)。

* **横断ダッシュボード:** brew / npm / Composer を **別行** で表示。件数は合算しない ([maintenance-store-npm-composer-decision.md §6](maintenance-store-npm-composer-decision.md))。
* **npm global:** `global-npm` の list / check / update / install + `npm audit --json` (Adapter)。
* **Composer global:** `global-composer` 同上 + `composer audit` (`COMPOSER_HOME`)。
* **Maintenance Store:** `slices.npm` / `slices.composer` の **単一 merge** 書込。`slices.brew` は読取のみ。
* **S2J 共通 UI:** サイドバーは [S2J Source List](https://github.com/stein2nd/s2j-source-list)、About は [S2J About Window](https://github.com/stein2nd/s2j-about-window) を採用 (CozyBrew と同系)。
* **Catalog (npm / Composer):** 公式 [npmjs.com](https://www.npmjs.com/) / [Packagist](https://packagist.org/) への匿名 read-only 参照 ([workspace_shell_spec.md §6.5](workspace_shell_spec.md))。

### 2.1.1. 現行リポジトリでできること / まだのこと `{@overview:s2-1-1}`

| 領域 | プロダクトゴール | 現行 (2026-11-29) |
| --- | --- | --- |
| 仕様 (`docs/`) | 索引 + 6spec + メモ | ✅ `specs.md` ほか整備中。アプリケーション未ビルド |
| ダッシュボード Homebrew 行 | Store 読取、3つの指標 | ❌ P0 |
| npm 行 + Refresh + merge | 単一 merge | ❌ P1 |
| Composer 行 | 同上 | ❌ P2 |
| 一覧、詳細、確認付き update | CozyBrew 型 | ❌ P3 |
| user-state、巡回 | acknowledgment | ❌ P4 |
| CozyBrew 深リンク | `s2j-cozy-brew://` | ❌ P5 |
| brew 操作 | 一切しない | ✅ 設計上の非目標 |

### 2.2. 非機能要件 `{@overview:s2-2}`

* `global-npm` / `global-composer` の **マニフェストマージ規則を GUI で再定義しない**。
* 各エコシステムの **フル自動 CI** (実機の global install) は範囲外。Golden パース、Store merge はリポジトリ内で検証する。
* Swift Package + Xcode App Target 分離 ([architecture.md](architecture.md))。
* App Group `group.com.s2j.maintenance` で CozyBrew と JSON を共有する。
* CI: `docs-lint.yml`、`swift-quality.yml` (アプリケーション実装後に本番化)。

---

## 3. S2J CozyBrew との関係 `{@overview:s3}`

| 観点 | S2J CozyBrew | S2J CLI Manager |
| --- | --- | --- |
| 正本操作 | `brew` 実行 | `global-npm` / `global-composer` |
| Maintenance 書込 | `slices.brew` (三軸) | `slices.npm` / `slices.composer` |
| Security (brew) | `brew vulns` | **読取のみ** |
| Security (npm / Composer) | なし | audit Adapter |
| Custom URL 送信 | 受信 (`s2j-cozy-brew://`) | v1は **送信のみ** ([decision §6.3](maintenance-store-npm-composer-decision.md)) |

CozyBrew v1.1.0で `#21` / `#22` がそろっているため、CLI Manager は **friend 消費側** から着手する ([cozybrew-issues-21-22-implementation-memo.md](cozybrew-issues-21-22-implementation-memo.md))。

---

## 4. 準拠仕様 `{@overview:s4}`

[COMMON_SPEC.md](https://github.com/stein2nd/xcode-common-specs/blob/main/docs/COMMON_SPEC.md) に準拠します (技術スタック、ローカライズ、テスト、デザイン規約)。差分は [design_spec.md](design_spec.md) を参照してください。
