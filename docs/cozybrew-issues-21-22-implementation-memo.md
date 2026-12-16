# S2J CLI Manager — CozyBrew `#21` / `#22` 実装メモ

> **目的:** [S2J CozyBrew](https://github.com/stein2nd/s2j-cozy-brew) で入ったメンテナンス共有、`brew vulns` を、**S2J CLI Manager** からどう消費・拡張するかを整理する。  
> **正本:** [s2j-maintenance-store `docs/maintenance-sharing-spec.md`](https://github.com/stein2nd/s2j-maintenance-store/blob/main/docs/maintenance-sharing-spec.md)・[CozyBrew `docs/brew-vulns-spec.md`](https://github.com/stein2nd/s2j-cozy-brew/blob/main/docs/brew-vulns-spec.md)。  
> **関連:** [TERMS.md](TERMS.md)、[maintenance-store-npm-composer-decision.md](maintenance-store-npm-composer-decision.md)、[responsibility-boundaries.md](responsibility-boundaries.md)。

---

## 1. CozyBrew v1.1.0で入ったもの (サマリ) `{@cozybrew-issues-21-22-implementation-memo:s1}`

| 領域 | 内容 |
| --- | --- |
| **#21** | SPM ターゲット **`S2JMaintenanceStore`**、`MaintenanceSnapshotMerger` (`@_spi(S2JFriend)`)、App Group **`group.com.s2j.maintenance`**、`maintenance-snapshot.json` / `user-state.json`、`BrewMaintenanceSnapshotCoordinator` |
| **#22** | **`brew vulns --json`** → `BrewVulnsParser` / `BrewVulnsSummary`、サイドバー **Security** タブ、`refreshSecuritySnapshot()` (`refreshApplicationState` と非ブロック)、vulns 軸の merge と delta |
| **App** | Custom URL **`s2j-cozy-brew://open/security`** (`Info.plist` + `MainWindowView.onOpenURL`) |
| **UX** | Security バッジ: オープン CVE あり formula → 赤+件数、Refresh 成功かつ件数ゼロなら緑+ `0`。**Warnings (doctor) と混用しない** |
| **P5 (CozyBrew)** | Security ツールバー **「確認済みにする」** → `user-state.json` の `acknowledgments.brew.vulns` |
| **開発** | `BrewManager+MaintenanceAndSecurity` 分割、フィクスチャ `brew-vulns-*.json` |

---

## 2. Issue #21— メンテナンス状態の共有 `{@cozybrew-issues-21-22-implementation-memo:s2}`

### 2.1. 原則 (CLI Manager が守ること) `{@cozybrew-issues-21-22-implementation-memo:s2-1}`

| 原則 | CLI Manager の振る舞い |
| --- | --- |
| **正本** | Homebrew の **`brew` 実行、Upgrade は CozyBrew**。CLI Manager は `slices.brew` を **`MaintenanceSnapshotReader.load()` で読取のみ** |
| **書込** | `slices.npm` / `slices.composer` のみ **`mergeComposerOrNpmSlice`** (`callerBundleID == com.s2j.CLIManager`)。**v1は Refresh ごとに merge 一度** ([decision §1](maintenance-store-npm-composer-decision.md)) |
| **合算禁止** | ダッシュボードは **Homebrew 行、npm 行、Composer 行** (件数をひとつのバッジにしない) |
| **canonical / provisional** | 件数、`delta` はスナップショットが canonical。staleness プローブは **CLI Manager 専用**、表示ラベルで区別 ([responsibility-boundaries.md](responsibility-boundaries.md) R6) |

### 2.2. ストアの場所 `{@cozybrew-issues-21-22-implementation-memo:s2-2}`

CLI Manager も **同一 App Group ID** を entitlements に付与します (CozyBrew `CozyBrewApp.entitlements` 参照)。

| 条件 | パス |
| --- | --- |
| **本番** | `~/Library/Group Containers/group.com.s2j.maintenance/S2JMaintenance/` |
| ファイル | `maintenance-snapshot.json`、`user-state.json` |
| **Entitlement なし / テスト** | 環境変数 **`S2J_MAINTENANCE_STORE_ROOT`** 直下に同レイアウト、または CozyBrew 単体では `Application Support/com.s2j.CozyBrew/S2JMaintenance/` にフォールバック (`MaintenanceStorePaths`) |

### 2.3. JSON 形状 (schema v1) `{@cozybrew-issues-21-22-implementation-memo:s2-3}`

ルート型 **`MaintenanceSnapshot`** — `schemaVersion: 1`、`slices.brew | npm | composer`。

CozyBrew が書く **`slices.brew`** (`BrewMaintenanceSlice`) の主要フィールド:

| 区分 | フィールド |
| --- | --- |
| 件数 | `counts.outdatedFormulae`、`outdatedCasks`、`doctorWarnings`、`vulnerableFormulaCount`、`openVulnerabilityCount` |
| 鮮度 | `freshness.outdatedAt`、`doctorAt`、`vulnsAt` |
| 品質 | `complete.vulnsScan`、`capabilities.vulnsCommand` |
| 新規 (canonical) | `delta.*` (軸ごと。例: `outdatedFormulaeAdded`、`vulnerableFormulaeAdded`、`openVulnerabilityCountDelta`) |
| baseline 用 | `fingerprints.outdated`、`doctor`、`vulns` |

**brew 三軸 merge:** `BrewMaintenanceSnapshotCoordinator` が Refresh 成功ごとに **1軸ずつ** `mergeBrewAxis(.outdated | .doctor | .vulns)`。**npm / Composer は CLI Manager がスライス単位で単一 merge** (上記 decision)。

### 2.4. モジュール境界 `{@cozybrew-issues-21-22-implementation-memo:s2-4}`

| API | 利用者 |
| --- | --- |
| **Public** | `MaintenanceSnapshot` / スライス DTO、`MaintenanceStorePaths`、`MaintenanceSnapshotReader.load()`、`MaintenanceUserState` / `MaintenanceUserStateStore` |
| **`@_spi(S2JFriend)`** | `MaintenanceSnapshotMerger`、`MaintenanceFingerprints` |
| **触らない** | `BrewManager`、`brew` サブプロセス |

**パッケージ取り込み (案):**

* SPM: **[s2j-maintenance-store](https://github.com/stein2nd/s2j-maintenance-store)** **`main` 追従** ([decision §5](maintenance-store-npm-composer-decision.md))。実 revision は [Package.resolved](../Package.resolved)。
* CLI Manager: `import S2JMaintenanceStore` (読取) + `@_spi(S2JFriend) import S2JMaintenanceStore` (npm / Composer merge 時のみ)。

### 2.5. Merger の Bundle ID ガード `{@cozybrew-issues-21-22-implementation-memo:s2-5}`

他 ID は `MaintenanceStoreError.unauthorizedSliceWriter`。

| 操作 | 許可 `callerBundleID` |
| --- | --- |
| `mergeBrewAxis` | **`com.s2j.CozyBrew`** のみ |
| `mergeComposerOrNpmSlice(.npm \| .composer)` | **`com.s2j.CLIManager`** のみ |

### 2.6. `user-state.json` `{@cozybrew-issues-21-22-implementation-memo:s2-6}`

型 **`MaintenanceUserState`** — brew: `acknowledgments.brew.{outdated,doctor,vulns}` 各 `MaintenanceAxisAcknowledgment` (`acknowledgedAt`, `fingerprint`)。

CozyBrew 実装済み: Security **「確認済みにする」** → `acknowledgments.brew.vulns`。

CLI Manager 実装済み (v1):

* `acknowledgments.npm` / `acknowledgments.composer` — **単一** fingerprint ([decision §4](maintenance-store-npm-composer-decision.md)、[TERMS.md](TERMS.md))。
* ダッシュボード「前回の確認以降の新規」: スナップショット fingerprint と user-state を比較 (**last access ではなく acknowledged**)。

---

## 3. Issue #22— `brew vulns` / Security `{@cozybrew-issues-21-22-implementation-memo:s3}`

### 3.1. 用語 (再掲) `{@cozybrew-issues-21-22-implementation-memo:s3-1}`

| UI | CLI | 意味 |
| --- | --- | --- |
| **Warnings** | `brew doctor` | 環境・設定 (**brew 行のみ**) |
| **Security** | `brew vulns` | インストール済み **Formula** の OSV (**Cask 非対象**) |

### 3.2. ライフサイクル (CozyBrew 実装) `{@cozybrew-issues-21-22-implementation-memo:s3-2}`

* **`refreshSecuritySnapshot()`** — `brew vulns --json` を非同期実行。stdout から JSON 抽出、終了コード非ゼロでも有効 JSON があれば反映。
* **Homebrew v7+** の `patched` 列形式に対応済み (CHANGELOG)。
* 成功後 **`maintenanceCoordinator.mergeVulns(...)`** → `slices.brew` の vulns 軸のみ更新。
* `capabilities.vulnsCommand: false` — vulns 非対応 brew 時 (`setVulnsCapabilityUnavailable`)。

件数定義 (**スナップショットと UI で同一**):

| 名称 | 意味 |
| --- | --- |
| `vulnerableFormulaCount` | オープン CVE をひとつ以上持つ **formula 数** |
| `openVulnerabilityCount` | オープン **エントリ合計** |
| `delta.vulnerableFormulaeAdded` / `Removed` | 前回 **成功スキャン** からの formula 名集合差分 |

### 3.3. CLI Manager ダッシュボード (Homebrew 行) `{@cozybrew-issues-21-22-implementation-memo:s3-3}`

Homebrew 行は **Outdated / Warnings / Security の3つ** ([decision §6.1](maintenance-store-npm-composer-decision.md)):

1. `MaintenanceSnapshotReader.load()?.slices.brew`
2. `counts` + `freshness.*At` + `complete.vulnsScan`
3. 「新規」表示は **`delta`** (canonical)。古い場合のみ staleness (provisional)
4. タップ → CozyBrew 起動。**v1の URL:** `s2j-cozy-brew://open/security` ([decision §6.3](maintenance-store-npm-composer-decision.md))

**やってはいけない:** CLI Manager から `brew vulns` を canonical として実行・上書き。

---

## 4. 連携チェックリスト (CozyBrew 観点、P 番号は共有しない) `{@cozybrew-issues-21-22-implementation-memo:s4}`

CLI Manager の実装フェーズ正本は [cli-manager-implementation-memo.md §7](cli-manager-implementation-memo.md) (P0– P5)。ここは **連携・検証** のみ。

### 読取・表示 `{@cozybrew-issues-21-22-implementation-memo:s-h014}`

* [x] App Group `group.com.s2j.maintenance` (Team 一致、`CLIManagerApp.entitlements`)
* [x] SPM: `S2JMaintenanceStore` 依存 ([s2j-maintenance-store](https://github.com/stein2nd/s2j-maintenance-store) **`main` 追従**)
* [x] `MaintenanceSnapshotReader` で Homebrew 行 (Outdated / Warnings / Security)
* [x] CozyBrew 起動 + `s2j-cozy-brew://` (v1: security)

### npm / Composer 書込 `{@cozybrew-issues-21-22-implementation-memo:s-npm-composer}`

* [x] Adapter Refresh 後 `mergeComposerOrNpmSlice` **1回** / スライス (`MaintenanceStoreBootstrap` 前処理あり)
* [x] fingerprint / delta は decision §2–3のマッピング

### user-state と staleness `{@cozybrew-issues-21-22-implementation-memo:s-user-state-staleness}`

* [x] `acknowledgments.npm` / `composer` (v1単一)
* [x] provisional 表示はラベル必須 (R6)

---

## 5. 開発・検証のヒント `{@cozybrew-issues-21-22-implementation-memo:s5}`

```bash
# 共有ストアを固定ディレクトリに (両アプリケーションのスキームに同じ値を設定)
export S2J_MAINTENANCE_STORE_ROOT="$PWD/.sandbox/maintenance-store"
```

* CozyBrew で Refresh (Installed / Outdated / Warnings / Security) 後、`$S2J_MAINTENANCE_STORE_ROOT/S2JMaintenance/maintenance-snapshot.json` を CLI Manager が読めることを確認。
* Golden: CozyBrew テストの `brew-vulns-*.json` と Service テストの merge 期待値を参照。

---

## 6. 関連リンク `{@cozybrew-issues-21-22-implementation-memo:s6}`

* [GitHub #21](https://github.com/stein2nd/s2j-cozy-brew/issues/21)
* [GitHub #22](https://github.com/stein2nd/s2j-cozy-brew/issues/22)
* CozyBrew [CHANGELOG v1.1.0](https://github.com/stein2nd/s2j-cozy-brew/blob/main/CHANGELOG.md)
