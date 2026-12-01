# S2J CLI Manager — Global npm Adapter — 実装メモ

> **CLI 正本:** [global-npm-setup](https://github.com/stein2nd/global-npm-setup) (`global-npm`)。仕様は `docs/` ( [specs.md](https://github.com/stein2nd/global-npm-setup/blob/main/docs/specs.md) 入口)。  
> **方針:** マニフェストマージ、ncu 引数は **再実装しない**。GUI はサブコマンド呼び出しと出力解釈に専念。  
> **Store / merge:** [maintenance-store-npm-composer-decision.md](maintenance-store-npm-composer-decision.md)、[TERMS.md](TERMS.md)。

---

## 1. CLUI 契約 (再掲) `{@global-npm-adapter-implementation-memo:s1}`

**セットアップディレクトリ:** デフォルト `~/.config/global-npm` (`GLOBAL_NPM_SETUP_DIR` で上書き可)。

定番フロー: `check` → `update` → `install` (`install` 単体では ncu しない)。GUI 単体操作は **`upgrade` / `remove`** が正本 (一括は従来どおり update + install)。

| サブコマンド | 役割 | GUI での主用途 |
| --- | --- | --- |
| `check` | ncu 相当の更新確認 | Outdated 件数・一覧の取得 |
| `update` | 実効 `package.json` の range 更新 | 確認後の一括 / 単体更新の前段 |
| `install` | `npm install -g` 列挙実行 | 変更の反映 |
| `sync` | upstream + user-deps → 実効 manifest | `check` 前は CLI 内で自動 (GUI から直接呼ばない想定) |
| `add` | user-deps 追記 | 将来: パッケージ追加 UI |
| `list` | `npm ls -g --depth=0` / `--format json` | Installed 一覧 |
| `upgrade` | **v2.4.0+** 単体 manifest + global 更新 | GUI の Outdated 行 **Upgrade** |
| `remove` | **v2.4.0+** user-deps + sync + `npm uninstall -g` | GUI **Uninstall** |

---

## 2. Adapter 表面 (Swift 案) `{@global-npm-adapter-implementation-memo:s2}`

```text
protocol NpmGlobalAdapter: Sendable {
  func runList() async throws -> [GlobalPackageRow]
  func runCheck() async throws -> NpmCheckResult
  func runUpdate() async throws -> ProcessResult
  func runInstall() async throws -> ProcessResult
  func runUninstallGlobal(name: String) async throws -> ProcessResult  // global-npm remove
  func runUpgradePackage(name: String, wanted: String?) async throws -> ProcessResult
  func runAuditJSON() async throws -> NpmAuditResult  // global-npm 外。§4
}
```

実装 `GlobalNpmProcessAdapter`:

* `Process` で `global-npm` を実行 (引数配列、環境 `PATH` — 通常は `global-npm` と同じ `bin` に `node` あり + `GLOBAL_NPM_SETUP_DIR`)。
* stdout / stderr を `AsyncThrowingStream` で UI に渡す。
* **終了コード** をドメインエラーにマップ (黙殺しない)。

---

## 3. 出力パース (v1方針) `{@global-npm-adapter-implementation-memo:s3}`

**指針:** パース不能時は **生ログ表示 + Refresh 再試行**。件数バッジは「取得失敗」と区別。

**互換:** `--format json` で exit `1` (未知オプション) のとき、**旧 `global-npm` (< v2.4)** 向けに引数なし `check` / `list` と legacy `npm install -g` / `uninstall` にフォールバック。

**実装:** `CluiJson.rootObject` (`schemaVersion == 1`)、`Sources/CLIManagerAdapters/NpmGlobalAdapter.swift`。

| コマンド | 現状 (CLUI) | GUI v1 |
| --- | --- | --- |
| `list` | `list --format json` (`schemaVersion: 1`、v2.4.0+) | JSON 優先、`tree` テキスト fallback |
| `check` | `check --format json` (v2.4.0+) | JSON 優先、ncu `time` テキスト fallback ([cli-json.md](https://github.com/stein2nd/global-npm-setup/blob/main/docs/cli-json.md)) |
| `upgrade` / `remove` | v2.4.0サブコマンド | GUI 単体操作は `global-npm upgrade` / `remove` (legacy は `npm install -g` / `uninstall`) |
| `update` / `install` | inherit 多め | ログ主体。成功後に `check` / `list` で再同期 |

---

## 4. セキュリティ監査 (npm) `{@global-npm-adapter-implementation-memo:s4}`

`global-npm` には **audit サブコマンドがない** (CHANGELOG の audit は開発依存の話)。

CLI Manager Adapter で **別途** 実行する:

| 項目 | 内容 |
| --- | --- |
| コマンド | **`$SETUP_DIR`** で `npm audit --json` ([decision §5](maintenance-store-npm-composer-decision.md)) |
| 正本 | audit 結果の canonical は **Refresh 後に `slices.npm` に単一 merge** |
| CozyBrew | **混同しない** (brew vulns 行と別) |

件数: `audit.metadata.vulnerabilities` 等 (npm audit JSON v2 / v3は実装時にフィクスチャ固定)。

---

## 5. `slices.npm` merge (Maintenance Store) `{@global-npm-adapter-implementation-memo:s5}`

v1は CozyBrew v1.1.0互換: JSON は `BrewMaintenanceSlice` 形だが **意味論マッピング** で読む ([decision §2](maintenance-store-npm-composer-decision.md))。中期で `NpmMaintenanceSlice` に移行。

### 5.1. Refresh = 単一 merge `{@global-npm-adapter-implementation-memo:s5-1}`

1回の npm メンテナンス Refresh:

1. `global-npm check`
2. (必要なら) `npm audit --json` (cwd = `$SETUP_DIR`)
3. `MaintenanceSnapshotMerger.mergeComposerOrNpmSlice(.npm, callerBundleID: "com.s2j.CLIManager", transform: …)` **1回**

`transform` 内で outdated 用 counts / freshness / fingerprints / delta と audit 用を **同時に** 書く (軸分割は Coordinator 内ロジックのみ)。

| 論理軸 | `BrewMaintenanceSlice` 上の載せ方 (v1) |
| --- | --- |
| outdated | `counts.outdatedFormulae`、`freshness.outdatedAt`、`fingerprints.outdated`、`delta` |
| audit | `counts.openVulnerabilityCount`、`freshness.vulnsAt`、`fingerprints.vulns` |

### 5.2. fingerprint / delta `{@global-npm-adapter-implementation-memo:s5-2}`

* v1: Coordinator 内で `MaintenanceFingerprints` と **同じハッシュ規則** ([decision §3](maintenance-store-npm-composer-decision.md))。
* **delta:** check 前後の outdated パッケージ名集合差分。

### 5.3. user-state `{@global-npm-adapter-implementation-memo:s5-3}`

`acknowledgments.npm`: v1は **単一** `MaintenanceAxisAcknowledgment` (Refresh 後スライス全体の fingerprint)。中期で outdated / audit ネスト ([decision §4](maintenance-store-npm-composer-decision.md))。

---

## 6. ダッシュボード・画面 `{@global-npm-adapter-implementation-memo:s6}`

ランタイム: `slices.brew` で formula 名 **`node`** outdated なら **CozyBrew** 誘導 ([decision §7](maintenance-store-npm-composer-decision.md): 完全一致、Cask 無視)。

| UI 要素 | Adapter データ |
| --- | --- |
| npm 行、Outdated | `slices.npm` counts + `delta` |
| npm 行、**Security** | audit 軸 counts ( **Warnings は brew 専用**。[TERMS.md](TERMS.md)) |
| Installed / Outdated タブ | `list` + `check` 合成表示 |
| Outdated 行 Upgrade | `global-npm upgrade [--to wanted]` |
| Uninstall | `global-npm remove` |
| Security 詳細 | audit JSON 解析 |
| History | `GlobalOperationHistoryStore` (Upgrade / Uninstall 成功時) |

---

## 7. テスト・開発 `{@global-npm-adapter-implementation-memo:s7}`

| 種別 | 方針 |
| --- | --- |
| 単体 | パーサー Golden (`list` / `check` **JSON v1** + テキスト)、audit JSON フィクスチャ |
| 結合 | `S2J_MAINTENANCE_STORE_ROOT` で merge 後 JSON を検証 |
| 手動 | 実機 `global-npm` + Node brew 版と PATH 差の確認 |

---

## 8. 実装チェックリスト `{@global-npm-adapter-implementation-memo:s8}`

* [x] `NpmMaintenanceCoordinator`: check + audit → 単一 merge
* [x] npm マッピング表どおりの `transform` 実装
* [x] audit cwd = `$SETUP_DIR`
* [x] `acknowledgments.npm` (v1単一 fingerprint)
* [x] `check` / `list` JSON 優先 (global-npm **v2.4.0+**、[#13](https://github.com/stein2nd/global-npm-setup/issues/13))
* [x] GUI 単体 `upgrade` / `remove` CLUI 接続
* [x] Composer 側 JSON / CLUI 単体操作 → [global-composer-setup #7](https://github.com/stein2nd/global-composer-setup/issues/7) (v1.2.0+)
