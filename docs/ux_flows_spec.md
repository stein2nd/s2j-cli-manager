# S2J CLI Manager — UX フロー仕様

本ドキュメントでは、**ダッシュボード** を中心としたフローと、**S2J CozyBrew から逆輸入する汎用画面** を定義します。CozyBrew 正本は [ux_flows_spec.md](https://github.com/stein2nd/s2j-cozy-brew/blob/main/docs/ux_flows_spec.md) です。

---

## 1. 起動フロー `{@ux_flows_spec:s1}`

### 1.1. 起動時 `{@ux_flows_spec:s1-1}`

1. アプリケーション起動。
2. `MaintenanceSnapshotReader.load()` で Store を読む (失敗時は空状態 + 診断)。
3. **ダッシュボード** を表示 (Homebrew 行はスナップショット、npm / Composer は未取得ならプレースホルダ)。
4. PATH で `global-npm` / `global-composer` を検出 (未検出でもダッシュボードは開く)。

### 1.2. CozyBrew とは異なる点 `{@ux_flows_spec:s1-2}`

| CozyBrew | CLI Manager |
| --- | --- |
| `BrewNotAvailableView` で brew 導入 | **brew 導入 UI は持たない** |
| brew 未検出で全画面ブロック | CozyBrew 行は「CozyBrew を開く」誘導のみ |

---

## 2. CozyBrew から逆輸入する汎用画面 `{@ux_flows_spec:s2}`

**方針:** CozyBrew の SwiftUI 部品の **概念と責務** を移植し、依存は `CLIManagerUIComponents` (または共有 SPM 化を中期で検討) に閉じる。コードのコピー & ペーストより **状態機械と文言** の一致を優先します。

| CozyBrew (参照) | CLI Manager での用途 | 優先 |
| --- | --- | --- |
| `MainWindowView` + `NavigationSplitView` | npm / Composer ワークスペースの骨格 | P3 |
| `S2JSourceListAdapter` | サイドバー: Installed / Outdated / Security | P3 |
| `PackageRowView` | `WorkspaceView` 一覧行 (Update Available、`vA → vB`、Upgrade prominent) | P3 |
| `PackageDetailView` | パッケージ詳細 (バージョン、homepage リンク) | 将来 |
| `InstallFlowView` | 単体 **Upgrade** / **Uninstall** 確認ダイアログ + 一括 update + install | P3 |
| `InstallProgressView` | 子プロセスログストリーム + キャンセル | P3 |
| `BrewOperationOverlay` | 長時間 install の blocking | P3 |
| `BrewAlertView` | パース失敗、CLI エラーの friendly + raw log | P3 |
| `BrewOperationOverlay` の `passwordFriendly` 相当 | **v1非適用** (sudo 系は CozyBrew 委譲) | — |
| `PackageUpgradeFailurePanel` | global 更新失敗時の再試行・ログ (ターミナル委譲は最小) | P3以降 |
| About (`AboutView` + `Window`) | メニュー About | P0 |
| Settings 薄型 | 将来: setup パス表示のみ (brew config は持たない) | P4候補 |

### 2.1. 逆輸入しないもの `{@ux_flows_spec:s2-1}`

| CozyBrew 機能 | 理由 |
| --- | --- |
| Warnings (doctor) タブ | brew 専用。ダッシュボード行の数値のみ |
| Security タブ (`brew vulns` UI) | CozyBrew で開く |
| Taps / Formulae カタログ | Homebrew 正本 |
| `BrewNotAvailableView` | brew 非担当 |
| Cakebrew 移行 | 無関係 |
| History (`BrewOperationHistoryStore`) | **導入済み (v1):** `GlobalOperationHistoryStore` — npm / Composer の Upgrade / Uninstall のみ。検索 UI は Cozy Brew 完全 parity で将来エクステンション |

---

## 3. ダッシュボードフロー `{@ux_flows_spec:s3}`

### 3.1. 行の操作 `{@ux_flows_spec:s3-1}`

| 行 | タップ / Refresh | 結果 |
| --- | --- | --- |
| Homebrew | 行タップ | CozyBrew 起動 or `s2j-cozy-brew://open/security` (P5) |
| Homebrew | Refresh なし (読取のみ) | — |
| npm | Refresh | P1の Coordinator: check + audit + merge |
| Composer | Refresh | P2同上 |

**巡回 UX (P4):** 推奨順 brew 確認 → npm → Composer。brew に問題があっても npm Refresh は可能 ([decision §6.2](maintenance-store-npm-composer-decision.md))。

### 3.2. ランタイム誘導 `{@ux_flows_spec:s3-2}`

`slices.brew` で `node` / `php` / `composer` が outdated のとき、該当エコシステム画面に **バナー** + CozyBrew リンクを表示します。

---

## 4. エコシステム操作フロー (npm / Composer 共通) `{@ux_flows_spec:s4}`

### 4.1. 基本フロー `{@ux_flows_spec:s4-1}`

```
サイドバーでセクション選択
  → Installed / Outdated: list 一覧 + check 由来の Outdated 判定
  → Outdated 行: [確認] → global-npm / global-composer upgrade [--to wanted]
  → 任意行: [確認] → global-npm remove
  → 一括 (将来): update → install
```

Refresh (メンテナンス) はツールバー:

```
check → (任意) audit → 単一 merge → ダッシュボード更新
```

### 4.2. 操作の共通仕様 (CozyBrew §2.2踏襲) `{@ux_flows_spec:s4-2}`

* **update / install** は非同期、ログをリアルタイム表示。
* 長時間 install は **blocking オーバーレイ** (一覧操作を抑止)。
* 失敗時: friendly メッセージ +「Show raw log」。
* キャンセル可能 (Process 終了)。

### 4.3. ワークスペース下部ログ (v1) `{@ux_flows_spec:s4-3}`

| 項目 | 仕様 |
| --- | --- |
| 保持 | **エコシステム別** (`npm` / `composer`)。`AppModel.workspaceLogs` — タブ切替で他方の文言を表示しない |
| 出自ヘッダー | 各メッセージ先頭に `— S2J Global npm Setup (global-npm) —` / `— S2J Global Composer Setup (global-composer) —` |
| 操作結果 | Upgrade / Uninstall / Refresh 失敗時に **当該タブ** へ記録。Refresh 開始時に Installed 一覧はクリア (stale 防止) |
| コピー | GroupBox ラベル横 **「コピー」** — クリップボードへ全文 (ヘッダー含む)。本文は `textSelection` で範囲選択可 |
| Maintenance 失敗 | merge エラー時は `maintenance-snapshot.json` の **絶対パス** と App Group 説明を追記 ([decision §1.1](maintenance-store-npm-composer-decision.md)) |

リアルタイム stdio ストリームは将来 (`InstallProgressView`)。v1は下部ログ + 操作直後の `combinedLog` が正本。

### 4.4. Outdated 一括 (Should、将来候補) `{@ux_flows_spec:s4-4}`

CozyBrew **Upgrade All** と同型の確認ダイアログを、global の一括 update に適用可能。v1は単体操作を優先します。

---

## 5. Security 詳細 (npm / Composer) `{@ux_flows_spec:s5}`

* サイドバー **Security** セクション (Warnings というラベルは使わない)。
* audit JSON を表形式またはツリーで表示。
* brew の Security 画面と **ナビゲーションを共有しない** (アプリケーション切替)。

---

## 6. メニュー・ウィンドウ (P0最小) `{@ux_flows_spec:s6}`

| 項目 | 挙動 |
| --- | --- |
| About S2J CLI Manager | `AboutView` |
| Settings (任意) | setup ディレクトリ、PATH 診断 |
| 環境診断 | `global-npm` / `global-composer` / `node` / `php` のバージョン表示 (read-only) |

**Homebrew 環境** ウィンドウ (CozyBrew G7) は **持たない** — CozyBrew を開く。

---

## 7. 現行実装 (2026-12-01) `{@ux_flows_spec:s7}`

| フロー | 実装 |
| --- | --- |
| ダッシュボード | ✅ P0 |
| Source List + Workspace (`NavigationSplitView`) | ✅ P3 |
| npm: list / check JSON + upgrade / remove (v2.4.0+) | ✅ |
| Composer: list / check JSON + upgrade / remove (v1.2.0+) | ✅ |
| Composer GUI PATH 補完 (`NodeGlobalNpmDiscovery` + `PhpExecutableDiscovery`) | ✅ |
| ワークスペースログ (エコシステム別 + コピー) | ✅ §4.3 |
| Maintenance merge 前 bootstrap | ✅ `MaintenanceStoreBootstrap` |
| History (操作一覧) | ✅ v1 (検索・空状態は Cozy Brew 簡略版) |
| blocking オーバーレイ / 詳細画面 | 一部 (busy は `ProgressView` のみ) |

更新は [status.md](status.md) と同期します。
