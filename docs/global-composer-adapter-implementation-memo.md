# S2J CLI Manager — Global Composer Adapter — 実装メモ

> **CLI 正本:** [global-composer-setup](https://github.com/stein2nd/global-composer-setup) (`global-composer`)。仕様は `docs/` ( [specs.md](https://github.com/stein2nd/global-composer-setup/blob/main/docs/specs.md) 入口)。  
> **姉妹:** [global-npm-setup](https://github.com/stein2nd/global-npm-setup) と **同型サブコマンド** (check / update / install / sync / add / list)。  
> **Store / merge:** [maintenance-store-npm-composer-decision.md](maintenance-store-npm-composer-decision.md)、[TERMS.md](TERMS.md)。

---

## 1. CLUI 契約 (再掲) `{@global-composer-adapter-implementation-memo:s1}`

| サブコマンド | 役割 | GUI での主用途 |
| --- | --- | --- |
| `check` | CCU `--dry-run` | Outdated 件数・一覧 |
| `update` | 実効 `composer.json` constraint 更新 | 確認後 update 前段 |
| `install` | global project に require 反映 | 変更の反映 |
| `sync` | upstream + user-deps | `check` 前は CLI 内で自動 |
| `add` | user-deps 追記 | 将来 UI |
| `list` | `composer global show` / `--format json` | Installed 一覧 |
| `upgrade` | **v1.2.0+** 単体 manifest + global | GUI Outdated 行 **Upgrade** |
| `remove` | **v1.2.0+** user-deps + sync + global remove | GUI **Uninstall** |

定番フロー: `check` → `update` → `install`。GUI 単体操作は **`upgrade` / `remove`**。

### 1.1. ディレクトリの分離 (重要) `{@global-composer-adapter-implementation-memo:s1-1}`

| 変数 | 役割 | デフォルト (macOS) |
| --- | --- | --- |
| `$SETUP_DIR` | overlay / 実効 manifest | `~/.config/global-composer` |
| `$COMPOSER_HOME` | Composer global project 実体 | `composer global config home` |

**同一にしない** ([global-composer-setup](https://github.com/stein2nd/global-composer-setup) 契約)。GUI は両方のパスを診断画面で表示可能にする。

---

## 2. Adapter 表面 (Swift 案) `{@global-composer-adapter-implementation-memo:s2}`

```text
protocol ComposerGlobalAdapter: Sendable {
  func runList() async throws -> ComposerListResult   // rows + composerHome
  func runCheck() async throws -> ComposerCheckResult
  func runUpdate() async throws -> ProcessResult
  func runInstall() async throws -> ProcessResult
  func runUpgradePackage(name: String, wanted: String?) async throws -> ProcessResult  // v1.2.0+
  func runUninstallGlobal(name: String) async throws -> ProcessResult               // v1.2.0+ remove
  func runAuditJSON() async throws -> ComposerAuditResult
}
```

`GlobalComposerProcessAdapter`: `global-composer` 子プロセス + 環境変数 (`GLOBAL_COMPOSER_SETUP_DIR`、`COMPOSER_HOME`)。GUI 起動時は **Node** (CLUI) / **`php`、`composer`** (子プロセス) の `bin` を PATH 先頭に足す (`NodeGlobalNpmDiscovery` / `PhpExecutableDiscovery`)。audit 時のみ working-dir 指定。

---

## 3. 出力パース (v1方針) `{@global-composer-adapter-implementation-memo:s3}`

| コマンド | 現状 | GUI v1 |
| --- | --- | --- |
| `list` | 1行目 `COMPOSER_HOME=` + パッケージ行 | 行パーサー + home パス保持 |
| `check` | `check --format json` (v1.2.0+) | JSON 優先、`group` テキスト / CCU 生 JSON fallback ([cli-json.md](https://github.com/stein2nd/global-composer-setup/blob/main/docs/cli-json.md)) |
| `list` | `list --format json` (v1.2.0+) | JSON 優先、`text` fallback |
| `upgrade` / `remove` | v1.2.0サブコマンド | `global-composer upgrade` / `remove` (legacy は全件 update+install / `composer global remove`) |
| `update` / `install` | inherit 多め | ログ + 完了後 `check` |

**互換:** `--format json` で exit `1` のとき旧 CLUI にフォールバック。実装: `CluiJson` / `ComposerGlobalAdapter`。

npm 側は [global-npm-adapter-implementation-memo.md §3](global-npm-adapter-implementation-memo.md) を参照。

---

## 4. セキュリティ監査 (`composer audit`) `{@global-composer-adapter-implementation-memo:s4}`

**`composer audit` はカレントの `composer.json` / vendor を見る**。global には **`COMPOSER_HOME` を working-dir** に指定する。

| 項目 | 内容 |
| --- | --- |
| コマンド例 | `composer --working-dir="$COMPOSER_HOME" audit --format=json` |
| 前提 | `composer.json` / `vendor` なし → audit スキップ、**install 誘導**、merge は outdated のみ ([decision §5](maintenance-store-npm-composer-decision.md)) |
| 正本 | **`slices.composer` に単一 merge** (CLI Manager)。CozyBrew / brew vulns と混同しない |

[global-composer-setup](https://github.com/stein2nd/global-composer-setup) に audit サブコマンドなし → **Adapter が `composer` を直接呼ぶ**。

---

## 5. `slices.composer` merge `{@global-composer-adapter-implementation-memo:s5}`

npm 同型。**Refresh = `check` → (必要なら) `composer audit` → `mergeComposerOrNpmSlice(.composer, …)` 1回** ([decision §1](maintenance-store-npm-composer-decision.md))。

v1の JSON 形とマッピングは npm メモ §5 / [decision §2](maintenance-store-npm-composer-decision.md) と同一規則。

### 5.1. user-state `{@global-composer-adapter-implementation-memo:s5-1}`

`acknowledgments.composer` (v1単一 fingerprint)。UI ラベルは **Composer**、JSON キーは `composer` ([TERMS.md](TERMS.md))。

---

## 6. ダッシュボード・画面 `{@global-composer-adapter-implementation-memo:s6}`

| UI 要素 | データ |
| --- | --- |
| Composer 行 | Outdated / **Security** (audit)。**Warnings なし** |
| Installed | `list` |
| Outdated | `check` |
| Security | audit JSON 解析 |

**巡回:** brew で formula **`php`** / **`composer`** outdated なら CozyBrew 誘導後に global Composer Refresh ([decision §6.2](maintenance-store-npm-composer-decision.md))。

---

## 7. ランタイム要件 (Adapter 診断) `{@global-composer-adapter-implementation-memo:s7}`

[global-composer-setup](https://github.com/stein2nd/global-composer-setup) 要求 (CLI プロセス側):

| ツール | 下限 |
| --- | --- |
| Node.js | v22.12+ (CLUI 実行) |
| PHP | 8.3+ |
| Composer | 2.3+ |
| CCU | global プラグインとして導入済み |

GUI は **検出失敗時** にセットアップ手順にリンク (brew / 公式ドキュメント)。**インストール自体は v1スコープ外** でもよい。

---

## 8. テスト・開発 `{@global-composer-adapter-implementation-memo:s8}`

* E2E 参考: [global-composer-setup](https://github.com/stein2nd/global-composer-setup) の `.sandbox/e2e` / `test/helpers/e2e-sandbox.ts` 構成。
* merge 検証: `S2J_MAINTENANCE_STORE_ROOT` + Merger SPI。
* audit: `COMPOSER_HOME` 欠落時の friendly エラー。

---

## 9. 実装チェックリスト `{@global-composer-adapter-implementation-memo:s9}`

* [x] `ComposerGlobalAdapter`: JSON 優先 `list` / `check`、`upgrade` / `remove` (v1.2.0+)
* [x] `ComposerCheckParser` / `ComposerListParser` — schema v1 + fallback
* [x] `EcosystemMaintenanceCoordinator.refreshComposer` — check + audit → 単一 merge (`MaintenanceRefreshFacade`)
* [x] v1マッピング表どおりの `transform` ([decision §2](maintenance-store-npm-composer-decision.md))
* [x] `acknowledgments.composer` (v1単一 fingerprint、`MaintenanceDashboardService.acknowledge`)
* Store / spec エクステンション → [decision §8](maintenance-store-npm-composer-decision.md)
