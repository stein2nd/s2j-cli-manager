# S2J CLI Manager — UX フロー仕様

本ドキュメントでは、**ルート・ナビゲーション**、**ワークスペース・シェル**、**ダッシュボード**、および **CozyBrew から逆輸入する汎用画面** を定義します。

* **シェル契約 (処理順序・プロトコル) の正本:** [workspace_shell_spec.md](workspace_shell_spec.md)
* **CozyBrew UX 正本:** [ux_flows_spec.md](https://github.com/stein2nd/s2j-cozy-brew/blob/main/docs/ux_flows_spec.md)

---

## 1. ルート・ナビゲーションとシェル `{@ux_flows_spec:s1}`

### 1.1. 上段 (エコシステム択一) `{@ux_flows_spec:s1-1}`

形式は **択一トグル** (radio 相当) です。将来 Ruby / Java / Python 等の Global Setup を追加するときはタブを増やす ([workspace_shell_spec.md §2.3](workspace_shell_spec.md))。

| タブ | UX |
| --- | --- |
| **TOP** | 横断ダッシュボード (§3) |
| **Homebrew** | **S2J Cozy Brew を起動** — アプリケーション内 brew ワークスペースは開かない ([workspace_shell_spec.md §7](workspace_shell_spec.md)) |
| **npm** / **Composer** | `NavigationSplitView` ワークスペース (§4) |

### 1.2. シェル手順 `{@ux_flows_spec:s1-2}`

npm / Composer 選択後は [workspace_shell_spec.md §4](workspace_shell_spec.md) の固定順序に従います (サイドバー → `onSelect` → Pane)。

### 1.3. CozyBrew との差分 (再掲) `{@ux_flows_spec:s1-3}`

| CozyBrew | CLI Manager |
| --- | --- |
| 単一エコシステム (Homebrew) | **TOP + 複数エコシステムタブ** |
| `BrewNotAvailableView` で brew 導入 | brew 導入 UI は **持たない**。Homebrew タブは CozyBrew 起動 |
| doctor / vulns / Formulae カタログを内製 | brew 詳細 UI は **CozyBrew 委譲**。npm / Composer は Provider が Pane を供給 |

### 1.4. 単一インスタンスとメインウィンドウ `{@ux_flows_spec:s1-4}`

* **重複起動:** CozyBrew と同様、2プロセス目は起動しない (既存を前面化)。契約は [COMMON_SPEC.md §2–3](https://github.com/stein2nd/xcode-common-specs/blob/main/docs/COMMON_SPEC.md)。
* **メインウィンドウ:** `WindowGroup` ではなく **単一 `Window`**。File ▸ New 相当は無効。
* **手動確認:** 起動中に Finder から再度開く／`open -a` でプロセスが増えないこと。

---

## 2. 起動フロー `{@ux_flows_spec:s2}`

### 2.1. 起動時 `{@ux_flows_spec:s2-1}`

1. アプリケーション起動。
2. `MaintenanceSnapshotReader.load()` で Store を読む (失敗時は空状態 + 診断)。
3. **TOP (ダッシュボード)** を表示。
4. PATH で `global-npm` / `global-composer` を検出 (未検出でもダッシュボードは開く)。

### 2.2. TOP → ワークスペース `{@ux_flows_spec:s2-2}`

* npm / Composer タブ選択でワークスペースに。直前のエコシステム選択、サイドバー選択は可能なら復元 (将来)。
* Homebrew タブ: 即 **CozyBrew 起動** (キャンセル時は TOP にとどまる想定)。

---

## 3. ダッシュボードフロー (TOP) `{@ux_flows_spec:s3}`

### 3.1. 行の操作 `{@ux_flows_spec:s3-1}`

| 行 | タップ / Refresh | 結果 |
| --- | --- | --- |
| Homebrew | 行タップ | CozyBrew 起動 or `s2j-cozy-brew://open/security` |
| Homebrew | Refresh なし (読取のみ) | — |
| npm | Refresh | Coordinator: check + audit + merge |
| Composer | Refresh | 同上 |

**巡回 UX:** 推奨順 brew → npm → Composer。brew に問題があっても npm Refresh は可能 ([maintenance-store-npm-composer-decision.md §6.2](maintenance-store-npm-composer-decision.md))。

### 3.2. ランタイム誘導 `{@ux_flows_spec:s3-2}`

`slices.brew` で `node` / `php` / `composer` が outdated のとき、該当エコシステムワークスペースに **バナー** + CozyBrew リンク。

---

## 4. ワークスペース (npm / Composer) `{@ux_flows_spec:s4}`

### 4.1. サイドバー (左) `{@ux_flows_spec:s4-1}`

CozyBrew `MainWindowView` 相当:

| セクション | 中身 |
| --- | --- |
| Warnings | エコシステム依存 (CLUI check 診断) |
| Environment | Detection / Version / config / paths / CLI data / Shortcuts ([workspace_shell_spec.md §6.2](workspace_shell_spec.md)) |
| Security | audit 結果 (brew vulns UI は **持たない**) |
| Installed packages | 子: Installed / Outdated / History |
| Catalog | [npmjs.com](https://www.npmjs.com/) / [Packagist](https://packagist.org/) 参照 (§4.5) |

* `S2J Source List`、リサイズ、バッジ色は CozyBrew 踏襲。
* **Security** / **Catalog** 選択時に件数を **遅延 refresh** ([workspace_shell_spec.md §3.1](workspace_shell_spec.md))。

### 4.2. 基本操作フロー `{@ux_flows_spec:s4-2}`

サイドバーでセクション選択
  * → onSelect (バッジ refresh)
  * → Installed / Outdated: list + check 由来の Outdated 判定
  * → Outdated 行: [確認] → `global-npm` / `global-composer` upgrade
  * → 任意行: [確認] → remove

Refresh (メンテナンス) はツールバー:

```
check → (任意) audit → 単一 merge → ダッシュボード / バッジ更新
```

### 4.3. ワークスペース下部ログ `{@ux_flows_spec:s4-3}`

リアルタイム stdio ストリームは将来 (`InstallProgressView`)。v1は下部ログ + 操作直後の `combinedLog` が正本。

| 項目 | 仕様 |
| --- | --- |
| 保持 | **エコシステム別** (`npm` / `composer`)。`AppModel.workspaceLogs` |
| 出自ヘッダー | `— S2J Global npm Setup (global-npm) —` / Composer 同様 |
| 操作結果 | Upgrade / Uninstall / Refresh 失敗時に **当該タブ** に記録 |
| コピー | GroupBox ラベル横 **「コピー」** |
| Maintenance 失敗 | 絶対パス + App Group 案内 ([maintenance-store-npm-composer-decision.md §1.1](maintenance-store-npm-composer-decision.md)) |

### 4.4. 操作の共通仕様 (CozyBrew §2.2踏襲) `{@ux_flows_spec:s4-4}`

* **update / install** は非同期、ログをリアルタイム表示 (将来)。
* 長時間 install は **blocking オーバーレイ**。
* 失敗時: friendly メッセージ +「Show raw log」。
* キャンセル可能 (Process 終了)。

### 4.5. Catalog `{@ux_flows_spec:s4-5}`

* Homebrew Formulae カタログの逆輸入は **しない** (→ CozyBrew)。
* npm: 公式 [npmjs.com](https://www.npmjs.com/) への **匿名 read-only** 閲覧 (WebView または外部ブラウザ)。
* Composer: 公式 [Packagist](https://packagist.org/) 同上。
* アルファベット区分・バッジは CozyBrew Catalog の **ナビゲーション思想** を踏襲 (`CatalogPageRangeBar` / `LazyVGrid` 折り返し、サイドバー件数はページ合計 + コンパクト表記 — [workspace_shell_spec.md §6.5](workspace_shell_spec.md))。

### 4.6. Outdated 一括 (将来) `{@ux_flows_spec:s4-6}`

CozyBrew **Upgrade All** 同型の確認ダイアログを global 一括 update に適用可能。v1は単体操作を優先。

---

## 5. CozyBrew から逆輸入する汎用 UI 部品 `{@ux_flows_spec:s5}`

**方針:** 概念・責務を移植し、**データ供給だけ** `EcosystemWorkspaceProviding` に委譲 ([workspace_shell_spec.md §5](workspace_shell_spec.md))。

| CozyBrew (参照) | CLI Manager | 優先 |
| --- | --- | --- |
| `MainWindowView` → `MainWorkspaceShell` | `MainWorkspaceShell` (npm / Composer) | ✅ |
| `S2JSourceListAdapter` | `CLIManagerSourceListSidebar` | ✅ |
| `PackageRowView` | `WorkspaceView` 一覧行 | ✅ |
| `InstallFlowView` | Upgrade / Uninstall 確認 | ✅ |
| `InstallProgressView` | ログストリーム (将来) | P3以降 |
| `BrewOperationOverlay` | 長時間 install blocking | 一部 |
| `BrewAlertView` | パース失敗 friendly + raw log | P3 |
| About + `Window` | `CLIManagerAboutView` | ✅ |
| Settings 薄型 | 将来 (移行はエコシステム別) | P4候補 |

### 5.1. 逆輸入しないもの (brew 専用) `{@ux_flows_spec:s5-1}`

brew **History** は CozyBrew 側。npm / Composer は `GlobalOperationHistoryStore`。

| CozyBrew 機能 | CLI Manager |
| --- | --- |
| brew doctor Warnings UI | TOP 行 + CozyBrew 起動 |
| `brew vulns` Security タブ | CozyBrew / URL |
| Taps / Formulae カタログ | CozyBrew |
| `BrewNotAvailableView` | 非担当 |
| Cakebrew 移行 | 無関係 |

---

## 6. Security 表示 (npm / Composer) `{@ux_flows_spec:s6}`

* サイドバー **Security** セクション。
* audit JSON を表またはツリーで表示。
* brew Security 画面と **ナビゲーションを共有しない** (アプリケーション / CozyBrew 切替)。

---

## 7. メニュー・ウィンドウ `{@ux_flows_spec:s7}`

| 項目 | 挙動 |
| --- | --- |
| About S2J CLI Manager | [S2J About Window](https://github.com/stein2nd/s2j-about-window) `AboutView` — 説明文は `CLIManagerL10n` (`about.markdown`、謝辞ボタン／`ACKNOWLEDGEMENTS.md` の案内 `about.acknowledgementsGuidance`)。**謝辞** はバンドル内生成ファイルを原文表示 |
| Settings (将来) | 一般 / 移行 / プライバシー |
| Homebrew 環境ウィンドウ | **持たない** — CozyBrew を開く |

---

## 8. 現行実装との差分 `{@ux_flows_spec:s8}`

更新は [status.md](status.md) と同期します。

| 項目 | 仕様 | 現行コード (目安) |
| --- | --- | --- |
| TOP ダッシュボード | §3 | ✅ `DashboardView` (`RootShellView`) |
| ルートタブ (TOP / brew / npm / Composer) | §1 | ✅ `RootShellView` (segmented) |
| `EcosystemWorkspaceProviding` | [workspace_shell_spec.md §5](workspace_shell_spec.md) | ✅ `GlobalEcosystemWorkspaceProvider` |
| Source List + Workspace | §4 | ✅ `MainWorkspaceShell` |
| Catalog → npm / Packagist | §4.5 | ✅ 外部ブラウザ ([workspace_shell_spec.md §6.5.2‑C](workspace_shell_spec.md)) |
| Environment 各ブロック | §4 / shell §6.2 | ✅ `WorkspaceEnvironmentPane` |
