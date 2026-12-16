# S2J CLI Manager — Maintenance Store — npm / Composer 設計決定 (v1)

> **状態:** 確定案 (`docs/`)。[SPEC.md §4.3](SPEC.md) に要約、[本章](maintenance-store-npm-composer-decision.md) が詳細正本。  
> **関連:** [TERMS.md](TERMS.md)、[cozybrew-issues-21-22-implementation-memo.md](cozybrew-issues-21-22-implementation-memo.md)、CozyBrew `docs/maintenance-sharing-spec.md`。

---

## 1. merge 戦略 `{@maintenance-store-npm-composer-decision:s1}`

### 1.1. v1 (短期・採用) `{@maintenance-store-npm-composer-decision:s1-1}`

1回の **「npm メンテナンス Refresh」** = `global-npm check` → (必要なら) `npm audit --json` → **`mergeComposerOrNpmSlice(.npm, …)` を一度だけ**。

* `transform` 内で outdated 用 counts / freshness / fingerprints / delta と audit 用を **まとめて** 書く。
* 軸分割は **アプリケーション内ロジック** のみ。ディスク書き込みは原子的に一度だけ。
* Composer も同型: `check` → `composer audit` → **単一の merge** (`.composer`)。

**理由:** CozyBrew v1.1.0の Merger は brew のみ `mergeBrewAxis`。npm/Composer は **スライス単位 API** のみ。

**実装 (CLI Manager):** `MaintenanceRefreshFacade` が merge 前に `MaintenanceStoreBootstrap.ensureStoreReady` を呼び、`maintenance-snapshot.json` がないとき **空スナップショット** (`schemaVersion: 1`) を作成する。`replaceItemAt` が「doesn't exist」で落ちた場合は **再作成して merge を1回リトライ** する。入口は `EcosystemMaintenanceCoordinator` + `mergeComposerOrNpmSlice`。

**Entitlements:** CLI Manager は CozyBrew と同一 **`group.com.s2j.maintenance`** (`CLIManagerApp.entitlements`) で App Group を共有します。未設定時は `Application Support/com.s2j.CozyBrew/S2JMaintenance/` にフォールバックし、Store パスがずれるため **Entitlements 必須** とします。

### 1.2. 中期 (CozyBrew / Store 先行) `{@maintenance-store-npm-composer-decision:s1-2}`

* `mergeNpmAxis` / `mergeComposerAxis` を `S2JMaintenanceStore` に追加。
* `maintenance-sharing-spec` §5.3を brew と同型に更新。
* CLI Manager は v1フローを軸 API に差し替え (挙動同等)。

---

## 2. スライス型 (v1型 → 中期) `{@maintenance-store-npm-composer-decision:s2}`

### 2.1. v1暫定 (CozyBrew v1.1.0互換) `{@maintenance-store-npm-composer-decision:s2-1}`

* JSON 上は既存の `BrewMaintenanceSlice` 形を `slices.npm` / `slices.composer` に載せる。
* **意味論マッピング** (フィールドの再解釈はドキュメントで固定、実装は専用 Coordinator で集約):

| `BrewMaintenanceSlice` フィールド | npm/Composer での意味 (v1) |
| --- | --- |
| `counts.outdatedFormulae` | outdated **パッケージ数** |
| `counts.openVulnerabilityCount` | audit **オープン件数** |
| `freshness.outdatedAt` | check 成功時刻 |
| `freshness.vulnsAt` | audit 成功時刻 (名前は Store エクステンションまで踏襲) |
| `fingerprints.outdated` | outdated パッケージ名集合 |
| `fingerprints.vulns` | audit 正規化入力 (v1は Store エクステンション前に Coordinator 内で算出し、既存 key に載せる) |

### 2.2. 中期 (採用方針) `{@maintenance-store-npm-composer-decision:s2-2}`

* **`NpmMaintenanceSlice` / `ComposerMaintenanceSlice`** (または共有 **`EcosystemMaintenanceSlice`**) を Store に追加。
* **`BrewMaintenanceSlice` を npm/Composer に流用しない** (フィールド名混乱を防ぐ)。
* schema v2移行時に v1マッピング表を migration ノートに残す。

---

## 3. fingerprint (v1) `{@maintenance-store-npm-composer-decision:s3}`

* v1: Coordinator 内で `MaintenanceFingerprints` と **同じハッシュ規則** (`sha256:` + hex) を用い、入力定義だけ npm/Composer 用に文書化。
* 中期: `MaintenanceFingerprints.outdatedPackages` / `auditFindings` 等を SPI に追加 (CozyBrew PR)。

---

## 4. user-state (v1) `{@maintenance-store-npm-composer-decision:s4}`

中期: brew と同様に `MaintenanceNpmAcknowledgments { outdated, audit }` にエクステンション。

| キー | v1 |
| --- | --- |
| `acknowledgments.npm` | **1オブジェクト** (`acknowledgedAt` + `fingerprint`)。fingerprint は **Refresh 後スライス全体** (outdated + audit 込み) |
| `acknowledgments.composer` | 同上 (UI ラベルは Composer) |

---

## 5. 未決項目の決定 (旧 §8 / §9) `{@maintenance-store-npm-composer-decision:s5}`

| 項目 | 決定 (v1) |
| --- | --- |
| `npm audit` cwd | **`$SETUP_DIR`** (実効 `package.json`)。[global-npm-setup layout](https://github.com/stein2nd/global-npm-setup/blob/main/docs/layout.md) と一致 |
| `check` パース (npm) | **v2.4.0+:** `check --format json` 優先 ([global-npm-setup cli-json.md](https://github.com/stein2nd/global-npm-setup/blob/main/docs/cli-json.md))。失敗時は ncu テキスト Golden |
| `list` パース (npm) | **v2.4.0+:** `list --format json` 優先。失敗時は `npm ls` ツリー Golden |
| `check` (Composer) | **v1.2.0+:** `check --format json` 優先 ([global-composer-setup cli-json.md](https://github.com/stein2nd/global-composer-setup/blob/main/docs/cli-json.md)) |
| `list` (Composer) | **v1.2.0+:** `list --format json` 優先。失敗時は `COMPOSER_HOME=` + show テキスト |
| audit / vendor 不整合 | `COMPOSER_HOME` に `composer.json` / `vendor` なし → audit スキップ、UI は **install 誘導**、merge は outdated のみ |
| SPM 依存 | **[s2j-maintenance-store](https://github.com/stein2nd/s2j-maintenance-store)** を **`main` 追従** (CozyBrew と `Package.resolved` でそろえる) |

---

## 6. ダッシュボード UX (B5 / B6 / B7) `{@maintenance-store-npm-composer-decision:s6}`

### 6.1. Homebrew カード (B6) `{@maintenance-store-npm-composer-decision:s6-1}`

**3サブ指標** (合算バッジなし):

| 表示 | ソース (`slices.brew`) |
| --- | --- |
| Outdated | `outdatedFormulae` + `outdatedCasks` (分けてもよい) |
| Warnings | `doctorWarnings` |
| Security | `vulnerableFormulaCount` (詳細で `openVulnerabilityCount`) |

タップ: Outdated / Warnings / Security ごとに CozyBrew 深リンク (v1は Security URL 確定、他は将来)。

### 6.2. 日次巡回 (B5) `{@maintenance-store-npm-composer-decision:s6-2}`

* **推奨順序:** brew (スナップショット確認) → npm → Composer。
* **ブロックしない:** brew に outdated があっても npm Refresh は可能。brew 行を **強調** し、ランタイム formula (`node` / `php` / `composer`) outdated 時は CozyBrew 誘導を併記。

### 6.3. Custom URL (B7) `{@maintenance-store-npm-composer-decision:s6-3}`

* **v1:** CLI Manager → CozyBrew のみ (`s2j-cozy-brew://open/security` 等、起動 + セクション)。
* **v1非目標:** `s2j-cli-manager://` の受信、XPC。
* **P5 (CLI Manager フェーズ):** 上記の整理実装。双方向 URL は v1.1+ 候補。

---

## 7. ランタイム formula マッピング (v1) `{@maintenance-store-npm-composer-decision:s7}`

`slices.brew.delta` / outdated 名リストと突合するとき:

| 用途 | formula 名 (v1) | 備考 |
| --- | --- | --- |
| Node.js | `node` | formula 名が **一致** (`node@22` 等は将来タップ) |
| PHP | `php` | 同上 |
| Composer (brew) | `composer` | 同上。**Cask は無視** |

`node@22` 等のバリアントは v1対象外 (将来タップ別表)。

---

## 8. CozyBrew へのフォロー (中期) `{@maintenance-store-npm-composer-decision:s8}`

* [ ] Store: `NpmMaintenanceSlice` / `ComposerMaintenanceSlice` + 軸 merge API
* [ ] `MaintenanceFingerprints` npm/Composer 入力
* [ ] `MaintenanceUserState` ネスト acknowledgment
* [ ] maintenance-sharing-spec §3.3 (npm/Composer スキーマ正本を s2j-cli-manager `docs/` と相互リンク)
