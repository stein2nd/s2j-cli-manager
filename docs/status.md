# S2J CLI Manager — 実装状況

| 項目 | 内容 |
| --- | --- |
| 最終更新 | 2026-12-31 (About L10n / Ack `noticeLocale` の仕様同期) |
| アプリケーション版 (正本) | `package.json` → **0.1.5** (build **5**) |
| 前提 (CozyBrew) | [S2J CozyBrew `docs/status.md`](https://github.com/stein2nd/s2j-cozy-brew/blob/main/docs/status.md) — Maintenance Store `#21` / `#22` は CozyBrew v1.1.0で提供済み |

---

## 概要 `{@status:s-h001}`

本ドキュメントは **現時点の実装スナップショット** を一ヵ所で確認するための索引です。細部の契約、Adapter 振る舞いの正本は `docs/` 配下の各メモと外部 CLUI / CozyBrew spec です。

## 目的 `{@status:s-h002}`

* モジュール別の完了度と、**今フォーカスすべき未了** を短時間で把握する。
* **100% 完了条件チェックリスト** で Must / Should を `[x]` / `[ ]` として追跡する。
* Xcode / Adapter 実装に入る前の「どこまでできているか」の入口にする。

## 非目的 `{@status:s-h003}`

* `global-npm` / `global-composer` の CLUI 契約定義 (各 setup リポジトリ `docs/`)。
* Store 契約 ([maintenance-sharing-spec.md](https://github.com/stein2nd/s2j-maintenance-store/blob/main/docs/maintenance-sharing-spec.md))。brew 実行・三軸 merge は CozyBrew 本体。

## 正本との関係 `{@status:s-h004}`

| トピック | 正本 |
| --- | --- |
| 製品全体、P0– P5 / シェル | [cli-manager-implementation-memo.md](cli-manager-implementation-memo.md) |
| ワークスペース・シェル、ルートナビ、Pane 契約 | [workspace_shell_spec.md](workspace_shell_spec.md) |
| Store / merge / UX 決定 | [maintenance-store-npm-composer-decision.md](maintenance-store-npm-composer-decision.md) |
| 用語・表記 | [TERMS.md](TERMS.md) |
| 責務境界 (SPEC 用) | [responsibility-boundaries.md](responsibility-boundaries.md) |
| npm Adapter | [global-npm-adapter-implementation-memo.md](global-npm-adapter-implementation-memo.md) |
| Composer Adapter | [global-composer-adapter-implementation-memo.md](global-composer-adapter-implementation-memo.md) |
| CozyBrew 連携 | [cozybrew-issues-21-22-implementation-memo.md](cozybrew-issues-21-22-implementation-memo.md) |
| 版番号同期 | `npm run version:sync` / [package.json](../package.json) |

**運用:** マイルストーン完了や P フェーズの前進のたびに、本ファイルの **最終更新** と下表を更新する。

**完了条件列:** `[x]` = 満たし済み、`[ ]` = 未。実装％は当該§の `[x]` 数 ÷ 全項目数 (ゲート外を除く)。

## 機能一覧 `{@status:s-h005}`

| 機能名 | 実装済み/未実装 | 実装％ | 完了条件 (100%) |
| --- | --- | --- | --- |
| 設計ドキュメント (`docs/`) | 完了 | 100 | [§設計ドキュメント](#status-spec-docs) (20/20) |
| リポジトリ基盤 (npm / CI) | 完了 | 100 | [§リポジトリ基盤](#status-repo-base) (7/7) |
| Swift Package / Xcode (Must) | 完了 | 100 | [§SPM・Xcode](#status-spm-base) (7/7) |
| P0: Store 読取、Homebrew 行 | 完了 | 100 | [§P0](#status-p0) (6/6) |
| P1: npm global | 完了 | 100 | [§P1](#status-p1) (5/5) |
| P2: Composer global | 完了 | 100 | [§P2](#status-p2) (6/6) |
| P3: Upgrade / Security UI (v1骨子) | 完了 | 100 | [§P3](#status-p3) (9/9) |
| P4: user-state と巡回 | 完了 | 100 | [§P4](#status-p4) (4/4) |
| P5: provisional と CozyBrew URL | 完了 | 100 | [§P5](#status-p5) (3/3) |
| P6: ワークスペース・シェル | 完了 | 100 | [§P6](#status-p6) (10/10) |

**現状:** macOS アプリケーション (SPM + XcodeGen)、`S2JMaintenanceStore` ([s2j-maintenance-store](https://github.com/stein2nd/s2j-maintenance-store) **`main` 追従**)、npm / Composer Adapter、**RootShellView** + **MainWorkspaceShell**、Environment / Catalog、Cozy Brew 連携、アイコン、ローカル `CLIManagerUITests`。Must **77/77** 完了。次フォーカスは [issue #1](https://github.com/stein2nd/s2j-cli-manager/issues/1) (Homebrew staleness)。`swift test` / `lint:swift` 緑 (CI 含む)。

**チェックリスト合計 (上表):** Must 項目 **77/77** 完了。

## 100% 完了条件チェックリスト `{@status:s100}`

[S2J CozyBrew `docs/status.md`](https://github.com/stein2nd/s2j-cozy-brew/blob/main/docs/status.md) 同型。検証は `npm run lint:docs` / GitHub Actions (`docs-lint.yml`、`swift-quality.yml`、`swift-test.yml`) を正本とする。

**2026-12-03改定:** 製品の100% には [workspace_shell_spec.md](workspace_shell_spec.md) の Must (ルートナビ、プロトコル指向シェル、Environment、Catalog) を含む。**P0– P5** は従来どおり **v1骨子** の完了線。差分の目安は [ux_flows_spec.md §8](ux_flows_spec.md)。

### 設計ドキュメント `{@status:s-h007}`

* [x] [specs.md](specs.md) 仕様索引
* [x] [overview.md](overview.md)
* [x] [architecture.md](architecture.md)
* [x] [models_spec.md](models_spec.md)
* [x] [ux_flows_spec.md](ux_flows_spec.md)
* [x] [workspace_shell_spec.md](workspace_shell_spec.md)(ルートナビ、シェル §4、Pane 契約、Catalog §6.5、D0)
* [x] [design_spec.md](design_spec.md)
* [x] [README.md](README.md) 索引、読む順番
* [x] [status.md](status.md) 実装状況の入口と本チェックリスト
* [x] [TERMS.md](TERMS.md)
* [x] [maintenance-store-npm-composer-decision.md](maintenance-store-npm-composer-decision.md)
* [x] [responsibility-boundaries.md](responsibility-boundaries.md)
* [x] [cli-manager-implementation-memo.md](cli-manager-implementation-memo.md) (P0– P5)
* [x] [global-npm-adapter-implementation-memo.md](global-npm-adapter-implementation-memo.md)
* [x] [global-composer-adapter-implementation-memo.md](global-composer-adapter-implementation-memo.md)
* [x] [cozybrew-issues-21-22-implementation-memo.md](cozybrew-issues-21-22-implementation-memo.md)
* [x] GitHub Actions `docs-lint.yml` (`npm run lint:docs`)
* [x] 本ファイルの見出しタグ (`{@status:s-features}` / `{@status:s100}` 等) — CozyBrew 同様 **手動** (`apply-heading-tags` の TARGETS 外)
* [x] [spec.md](spec.md) (責務 §0、包括仕様、Backlog)
* [x] [dependency_updates.md](dependency_updates.md) (npm / SPM pin、`version:sync`)

### リポジトリ基盤 `{@status:s-h008}`

* [x] `package.json` / `package-lock.json` (`version` / `buildNumber`)
* [x] `npm run version:sync` / `version:check` ([scripts/sync-app-version.mjs](../scripts/sync-app-version.mjs))
* [x] `.textlintrc.json` + `lint:docs`
* [x] `project.yml` + 実装済み [Package.swift](../Package.swift) (Core / Adapters / Maintenance / UI)
* [x] GitHub Actions `swift-test.yml` (SPM / XCTest)
* [x] `npm run lint:swift` がローカル、CI で緑 (Periphery は [`lint-periphery.sh`](../scripts/lint-periphery.sh))
* [x] リリース補助 — [`release-milestones.sh`](../scripts/release-milestones.sh)、[`release-commit-lib.sh`](../scripts/release-commit-lib.sh) (Cozy Brew 同型)

### Swift Package / Xcode (Must) `{@status:s-swift-package-xcode-must}`

* [x] `Package.swift` — ターゲット定義 (`CLIManagerApp`、Adapter モジュール)
* [x] SPM 依存: `S2JMaintenanceStore` ([s2j-maintenance-store](https://github.com/stein2nd/s2j-maintenance-store)、**`main` 追従** — CozyBrew と `Package.resolved` をそろえる)
* [x] App Group `group.com.s2j.maintenance` Entitlement + `REGISTER_APP_GROUPS` (`lint:maintenance-app-group`)
* [x] `Bundle ID` `com.s2j.CLIManager`
* [x] `xcodegen generate` + `CLIManagerApp` スキームで起動
* [x] `npm run version:sync` → `Info.plist` / `MARKETING_VERSION`
* [x] Acknowledgements (`ack:doctor` / `ack:generate`) — [ack.config.json](../ack.config.json) (`pipeline.engine: oss-notice`、`noticeLocale`、`xcode.appPath`、fork Syft)。About 本文は `CLIManagerL10n` (`about.markdown` / `about.acknowledgementsGuidance`)
* [x] GitHub Release 配布 zip — `release:upload-github-asset` ([dependency_updates.md](dependency_updates.md))

### P0: Maintenance 読取・ダッシュボード (Homebrew 行) `{@status:s-p0-maintenance-homebrew}`

正本: [cli-manager-implementation-memo §7](cli-manager-implementation-memo.md)、[cozybrew-issues-21-22-implementation-memo.md](cozybrew-issues-21-22-implementation-memo.md)

* [x] `MaintenanceSnapshotReader.load()` で `slices.brew` 表示
* [x] Homebrew 行 — Outdated / Warnings / Security の3つ ([decision §6.1](maintenance-store-npm-composer-decision.md))
* [x] CozyBrew 起動 + `s2j-cozy-brew://open/security`
* [x] `S2J_MAINTENANCE_STORE_ROOT` で開発時ストア共有
* [x] Refresh 前 `MaintenanceStoreBootstrap` (空 `maintenance-snapshot.json` / merge リトライ)
* [x] npm / Composer 行のプレースホルダ (件数未取得と区別)

### P1: npm global `{@status:s-p1-npm-global}`

正本: [global-npm-adapter-implementation-memo.md](global-npm-adapter-implementation-memo.md)

* [x] `NpmGlobalAdapter` (`global-npm` 子プロセス)
* [x] Refresh: `check` → `npm audit --json` (cwd = `$SETUP_DIR`) → **単一 merge** (`.npm`)
* [x] ダッシュボード npm 行 — Outdated / Security
* [x] v1マッピング表どおりの `transform` ([decision §2](maintenance-store-npm-composer-decision.md))
* [x] ランタイム `node` outdated 時の CozyBrew 誘導

### P2: Composer global `{@status:s-p2-composer-global}`

正本: [global-composer-adapter-implementation-memo.md](global-composer-adapter-implementation-memo.md)

* [x] `ComposerGlobalAdapter`
* [x] Refresh: `check` → `composer audit` (`COMPOSER_HOME`) → **単一 merge** (`.composer`)
* [x] ダッシュボード Composer 行 — Outdated / Security
* [x] `COMPOSER_HOME` 欠落時 install 誘導
* [x] 公式 `php` / `composer` formula outdated 時の CozyBrew 誘導
* [x] Finder 起動時 `global-composer` 向け PATH 補完 (`~/.composer/vendor/bin` 単体では `node` 不在)

### P3: GUI フロー (v1骨子、CozyBrew 型) `{@status:s-p3-gui-v1-cozybrew}`

正本: [ux_flows_spec.md §4](ux_flows_spec.md)。シェル統合後も Installed / Outdated の **行 UI 契約** は維持。

* [x] 一覧 / 詳細 / 確認付き `update` / `install`
* [x] ワークスペース下部ログ — エコシステム別保持、Setup ヘッダー、**コピー** ([ux_flows_spec.md §4.3](ux_flows_spec.md))
* [x] 進行ログ (v1: Refresh / 操作の `combinedLog` + 失敗メッセージ。stdio ストリームは将来)
* [x] Security 詳細画面 (audit JSON)
* [x] **Warnings ラベルを brew 行に限定** ([TERMS.md](TERMS.md))
* [x] Outdated 行: Cozy Brew 型表示 (`Update Available`、`v{current} → v{wanted}`、Upgrade `.borderedProminent`)
* [x] npm 単体 Upgrade / Uninstall (`global-npm upgrade` / `remove`、v2.4.0+)
* [x] Composer 単体 Upgrade / Uninstall (`global-composer upgrade` / `remove`、v1.2.0+)
* [x] History v1 (`GlobalOperationHistoryStore`)

### P4: user-state、巡回 `{@status:s-p4-user-state}`

* [x] `acknowledgments.npm` / `acknowledgments.composer` (v1単一 fingerprint)
* [x] 「確認以降の新規」= fingerprint 比較
* [x] 日次巡回 UX — brew → npm → Composer (**ブロックしない**)
* [x] brew 行強調 + ランタイム formula 誘導

### P5: provisional、深リンク `{@status:s-p5-provisional}`

* [x] staleness **provisional** 表示 (ラベル必須、[responsibility-boundaries.md](responsibility-boundaries.md) R6)
* [x] CLI Manager → CozyBrew Custom URL (v1)
* [x] `s2j-cli-manager://` 受信は **v1非目標** と文書・実装で維持 (`Info.plist` に URL Scheme なし)

### P6: ワークスペース・シェル (Must) `{@status:s-p6-must}`

正本: [workspace_shell_spec.md](workspace_shell_spec.md)、ロードマップ §9 (D1– D4)。実装差分: [ux_flows_spec.md §8](ux_flows_spec.md)。

* [x] **D1** — `WorkspaceContext`(読取・命令の境界、§5.3)
* [x] **D1** — `EcosystemWorkspaceProviding` + `NpmWorkspaceUI` / `ComposerWorkspaceUI`(§5.1)
* [x] **D2** — Installed / Outdated / History / Security を `pane(for:context:)` 経由 (§5.4、§6.3– §6.4)
* [x] **D2** — Warnings ペイン (npm / Composer、`check` 由来、§6.1)
* [x] **D2** — `MainWorkspaceShell`(または §4固定手順を満たす上位 View)
* [x] **D3** — ルート・ナビ TOP / Homebrew / npm / Composer (択一、§2)
* [x] **D3** — Homebrew タブ = **CozyBrew 起動のみ** (内製 brew ワークスペースなし、§7)
* [x] **D3** — §4手順5–7: セクション `onSelect`、Security / Catalog の遅延 refresh、バッジ
* [x] **D4** — Environment 全ブロック (Detection / Version / config / paths / CLI data / Shortcuts、§6.2)
* [x] **D4** — Catalog — npm: `/-/v1/search` qualifier フォーム / Composer: `packages/list.json` + バケット + 検索 (§6.5)

## 進行中の focus (短期) `{@status:s-focus}`

**P0– P6 (Must) は完了** (チェックリスト **77/77**、最新 Release **v0.1.5**)。以下は次に手を入れる候補と直近マイルストーンです。Backlog の正本は [spec.md §12](spec.md) (`{@spec:s12}`) と双方向に同期します。

### 次フェーズ (優先) `{@status:s-h018}`

| # | initiative | 状態 |
| --- | --- | --- |
| 1 | **Homebrew 行 staleness** — `freshness.*` / `generatedAt`、provisional 表示・閾値・ダッシュボードテスト | [issue #1](https://github.com/stein2nd/s2j-cli-manager/issues/1) (OPEN) |
| 2 | **配布・品質** — Release 運用、Adapter パース精度、E2E (任意) | 継続 |
| 3 | **UX (任意)** — History 検索、Cozy Brew との完全 parity | [ux_flows_spec.md §8](ux_flows_spec.md) |
| 4 | Store **中期** — `NpmMaintenanceSlice` / 軸 merge API (CozyBrew 先行) | [decision §5](maintenance-store-npm-composer-decision.md) |
| 5 | **XCUITest と CI** — `CLIManagerUITests` はローカルのみ。CI 組込みは未決 | Cozy Brew [testing_spec](https://github.com/stein2nd/s2j-cozy-brew/blob/main/docs/testing_spec.md) 同型 |

### 完了済み (直近マイルストーン) `{@status:s-h019}`

| # | initiative | 状態 |
| --- | --- | --- |
| — | **P0– P5** — Store、ダッシュボード、Adapter、GUI、user-state、provisional / URL | 完了 |
| — | **P6** — ワークスペース・シェル (D1– D4、[workspace_shell_spec.md §9](workspace_shell_spec.md)) | 完了 |
| — | **v0.1.x** — L10n / シェル (0.1.0)、ブランディング、Icon、CozyBrew 連携 (0.1.1)、UITests、`project.yml`、Ack 同期 (0.1.2) | [GitHub Releases](https://github.com/stein2nd/s2j-cli-manager/releases) |
| — | **外部 CLUI** — npm v2.4.0+ / Composer v1.2.0+ ([#13](https://github.com/stein2nd/global-npm-setup/issues/13) / [#7](https://github.com/stein2nd/global-composer-setup/issues/7)) | [§外部 CLUI Issue](#external-clui-issues) |
| — | SPM pin、`swift-deps.sh`、`release:*`、CI の3本 (`docs-lint` / `swift-quality` / `swift-test`) | [dependency_updates.md](dependency_updates.md) |
| — | `docs/spec.md` §9 / §11 / §12、本 `status.md` focus 更新 | 2026-12-05 |
| — | SPM `main` 追従、Ack `oss-notice` / Syft、`REGISTER_APP_GROUPS` — 仕様、[dependency_updates.md](dependency_updates.md) 同期 | 2026-12-16 |
| — | [`swift-deps.sh`](../scripts/swift-deps.sh) S2J 共通版 — [dependency_updates §`swift-deps.sh`](dependency_updates.md#scriptsswift-depssh-dependency_updatess-swift-deps) | 2026-12-18 |
| — | `lint-periphery.sh`、Ack SBOM 追跡 npm、`release-milestones` / `install-applications` の xcodegen 連携 — [dependency_updates.md](dependency_updates.md) | 2026-12-18 |
| — | **v0.1.4** — Periphery Index 分離、`swift-test` `build-release`、リリース補助スクリプト群 | 2026-12-20 |
| — | **v0.1.5** — About 本文 L10n、謝辞案内、`noticeLocale: ja`、SPM `main` revision 更新 | 2026-12-31 |
| — | `docs/` 設計メモ整合 (decision / TERMS / 横断 [WORKSPACE_SHELL](https://github.com/stein2nd/xcode-common-specs/blob/main/docs/WORKSPACE_SHELL.md) 等) | 完了 |

## 外部 CLUI 連携 Issue `{@status:s-clui-issue}`

CLI Manager は [global-npm-setup](https://github.com/stein2nd/global-npm-setup) / [global-composer-setup](https://github.com/stein2nd/global-composer-setup) の CLUI を子プロセスで呼びます。

**npm:** [@s2j/global-npm v2.4.0](https://github.com/stein2nd/global-npm-setup/releases/tag/v2.4.0) + [#13](https://github.com/stein2nd/global-npm-setup/issues/13) 追随済み。**Composer:** [global-composer v1.2.0](https://github.com/stein2nd/global-composer-setup/releases/tag/v1.2.0) で #3–#6提供済み。[#7](https://github.com/stein2nd/global-composer-setup/issues/7) 追随済み (2026-12-01)。

### global-npm-setup `{@status:s-global-npm-setup}`

| # | タイトル | CLUI (v2.4.0) | CLI Manager |
| --- | --- | --- | --- |
| [#9](https://github.com/stein2nd/global-npm-setup/issues/9) | `check --format json` | 済 | `NpmCheckParser` JSON 優先 |
| [#10](https://github.com/stein2nd/global-npm-setup/issues/10) | `list --format json` | 済 | `NpmListParser` JSON 優先 |
| [#11](https://github.com/stein2nd/global-npm-setup/issues/11) | 単体 `upgrade` | 済 | `global-npm upgrade` |
| [#12](https://github.com/stein2nd/global-npm-setup/issues/12) | `remove` | 済 | `global-npm remove` |
| [#13](https://github.com/stein2nd/global-npm-setup/issues/13) | 下流追跡 | — | **済** — Adapter + Cozy Brew 型行 UI + History |

### `global-composer-setup` `{@status:s-global-composer-setup}`

| # | タイトル | CLUI (v1.2.0) | CLI Manager |
| --- | --- | --- | --- |
| [#3](https://github.com/stein2nd/global-composer-setup/issues/3) | `check --format json` | 済 | `ComposerCheckParser` JSON 優先 |
| [#4](https://github.com/stein2nd/global-composer-setup/issues/4) | `list --format json` | 済 | `ComposerListParser` JSON 優先 |
| [#5](https://github.com/stein2nd/global-composer-setup/issues/5) | 単体 `upgrade` | 済 | `global-composer upgrade` |
| [#6](https://github.com/stein2nd/global-composer-setup/issues/6) | `remove` | 済 | `global-composer remove` |
| [#7](https://github.com/stein2nd/global-composer-setup/issues/7) | 下流追跡 | — | **済** — Adapter + 共有 `CluiJson` |

正本メモ: [maintenance-store-npm-composer-decision.md §5](maintenance-store-npm-composer-decision.md)、[global-npm-adapter-implementation-memo.md](global-npm-adapter-implementation-memo.md)、[global-composer-adapter-implementation-memo.md](global-composer-adapter-implementation-memo.md)。

## 関連リンク `{@status:s-h023}`

* [README.md](README.md) — ドキュメント索引
* [S2J CozyBrew status.md](https://github.com/stein2nd/s2j-cozy-brew/blob/main/docs/status.md) — brew / Store 側の完了状況
