# S2J CLI Manager — モデル定義仕様

本ドキュメントでは、**Adapter 出力** と **UI が消費する DTO** を定義します。Homebrew の `Formula` 型は **本アプリケーションでは定義しません** (CozyBrew の [models_spec.md](https://github.com/stein2nd/s2j-cozy-brew/blob/main/docs/models_spec.md) が正本)。`slices.brew` は `S2JMaintenanceStore` のデコード型をそのまま利用します。

---

## 1. 概要 `{@models_spec:s1}`

* **Global パッケージ行** — `list` パース結果 (npm / Composer 共通シェイプ)。
* **Check / Audit 結果** — Refresh とダッシュボード件数の入力。
* **Maintenance 表示モデル** — Store JSON のうち CLI Manager が読書する部分のビューモデル (書込は v1マッピング表どおり)。

---

## 2. GlobalPackageRow (Installed 一覧) `{@models_spec:s2}`

一覧・詳細の共通行です。

| プロパティ | 型 | 説明 |
| --- | --- | --- |
| `id` | `String` | パッケージ名 (一意) |
| `name` | `String` | 表示名 |
| `version` | `String?` | インストール済みバージョン |
| `ecosystem` | `Ecosystem` | `.npm` / `.composer` |
| `home` | `String?` | Composer のみ。`COMPOSER_HOME` (list 先頭行) |

**パース正本:** npm **v2.4.0+** は `list --format json` (`command: "list"`)。それ以前・失敗時はツリー行 Golden ([global-npm-adapter-implementation-memo.md §3](global-npm-adapter-implementation-memo.md))。

**表示 (UI):** Outdated 時は `check` 由来の `OutdatedPackage.current` / `wanted` と合成し、`v{current} → v{wanted}` を表示 (Cozy Brew `PackageRowView` 相当)。

---

## 3. Check 結果 (Outdated) `{@models_spec:s3}`

### 3.1. NpmCheckResult `{@models_spec:s3-1}`

| プロパティ | 型 | 説明 |
| --- | --- | --- |
| `packages` | `[OutdatedPackage]` | check から抽出 |
| `parsedAt` | `Date` | パース成功時刻 |
| `rawLog` | `String?` | パース失敗時の保持 |

### 3.2. OutdatedPackage `{@models_spec:s3-2}`

| プロパティ | 型 | 説明 |
| --- | --- | --- |
| `name` | `String` | パッケージ名 |
| `current` | `String?` | 現在 |
| `wanted` | `String?` | 更新後 range 想定 (取得できる場合) |

Composer **v1.2.0+** は `check --format json` ラッパー (`composerHome` ルート含む)。失敗時は CCU 生 JSON / group テキスト Golden。

npm **v2.4.0+** の JSON は `CluiJson` + `NpmCheckParser.parseSchemaV1Check` が正本 (`packages[].name` / `current` / `wanted`)。

---

## 3.3. GlobalOperationRecord (History) `{@models_spec:s3-3}`

Cozy Brew `BrewOperationRecord` に相当。**global 操作のみ** (brew は CozyBrew 側ストア)。

| プロパティ | 型 | 説明 |
| --- | --- | --- |
| `id` | `UUID` | 一意 |
| `date` | `Date` | 操作完了時 (JSON は UTC 日時文字列) |
| `ecosystem` | `Ecosystem` | `.npm` / `.composer` |
| `kind` | `Kind` | `.upgrade` / `.uninstall` |
| `packageName` | `String` | 対象パッケージ |
| `detail` | `String?` | CLUI ログ要約 (任意) |

永続化: `GlobalOperationHistoryStore` → `Application Support/S2JCLIManager/operation-history.json` (最大500件、新しい順)。

---

## 4. Audit 結果 (Security) `{@models_spec:s4}`

npm / Composer で **件数定義を UI で共通化** します (brew vulns とは別ラベル、[TERMS.md](TERMS.md))。

### 4.1. AuditSummary (共有) `{@models_spec:s4-1}`

| プロパティ | 型 | 説明 |
| --- | --- | --- |
| `openCount` | `Int` | ダッシュボード Security 件数 |
| `parsedAt` | `Date` | 成功時刻 |
| `findings` | `[AuditFinding]?` | 詳細画面用 (v1は省略可) |
| `complete` | `Bool` | パース / 実行成功 |

### 4.2. npm `{@models_spec:s4-2}`

* 入力: `npm audit --json` (v2 / v3— フィクスチャで固定)。
* `openCount` ← `metadata.vulnerabilities` 合算ルールを SPEC で単一化 (実装時にテスト固定)。

### 4.3. Composer `{@models_spec:s4-3}`

* 入力: `composer audit --format=json`。
* `COMPOSER_HOME` 不備時は `complete == false`、merge は outdated のみ ([decision §5](maintenance-store-npm-composer-decision.md))。

---

## 5. Workspace ログ (Presentation) `{@models_spec:s5-workspace-log}`

ワークスペース下部「ログ」欄の表示モデルです ([ux_flows_spec.md §4.3](ux_flows_spec.md))。

| プロパティ / API | 型 | 説明 |
| --- | --- | --- |
| `workspaceLogs` | `[Ecosystem: String]` (内部) | タブ別の最後のログ本文 |
| `logText` | computed `String` | `selectedEcosystem` に対応する本文のみ |
| `setWorkspaceLog(_:for:)` | — | ヘッダー付与、`npm` / `composer` へ書き込み |
| `maintenanceFailureMessage` | — | merge 失敗時、Store パスを追記 |

**非目標:** 単一バッファへの npm / Composer 混在表示 (回帰防止)。

---

## 6. ProcessResult (操作共通) `{@models_spec:s6}`

`update` / `install` の戻りです。

| プロパティ | 型 | 説明 |
| --- | --- | --- |
| `exitCode` | `Int32` | 終了コード |
| `log` | `String` | 結合ログ |
| `succeeded` | `Bool` | `exitCode == 0` |

UI は [ux_flows_spec.md §3](ux_flows_spec.md) の `InstallProgressView` パターンでストリーム表示します。

---

## 7. Maintenance 表示 (読取) `{@models_spec:s7}`

### 7.1. DashboardEcosystemRow (ビューモデル) `{@models_spec:s7-1}`

Store の生 JSON をそのまま UI に渡さないための薄いラッパーです。

| プロパティ | 型 | ソース |
| --- | --- | --- |
| `ecosystem` | `Ecosystem` | brew / npm / Composer |
| `outdatedCount` | `Int?` | brew: formulae + casks。npm/Composer: v1マッピング `outdatedFormulae` |
| `warningCount` | `Int?` | **brew のみ** (`doctorWarnings`) |
| `securityCount` | `Int?` | brew: vulns。npm/Composer: audit |
| `freshnessLabel` | `String` | 各軸の鮮度 (check / audit) の要約 |
| `hasNewSinceAck` | `Bool` | fingerprint vs user-state |

### 7.2. 書込用スライス (v1) `{@models_spec:s7-2}`

merge 入力は Coordinator が `BrewMaintenanceSlice` 形にマッピング ([maintenance-store-npm-composer-decision.md §2](maintenance-store-npm-composer-decision.md))。中期で `EcosystemMaintenanceSlice` に移行します。

---

## 8. user-state (v1) `{@models_spec:s8}`

| キー | 型 (論理) |
| --- | --- |
| `acknowledgments.npm` | 単一 `MaintenanceAxisAcknowledgment` |
| `acknowledgments.composer` | 同上 |

UI モデル `AcknowledgmentState` は Store 型をラップするだけにします (独自スキーマを増やさない)。
