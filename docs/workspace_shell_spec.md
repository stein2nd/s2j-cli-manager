# S2J CLI Manager — Workspace shell 仕様

> **状態:** 確定案 (`docs/`)。**S2J CLI Manager 固有** (ルートタブ、npm / Composer セクション、Adapter、ロードマップ) の正本です。  
> **横断 (導入判断、プロトコル、ペイン種別):** [xcode-common-specs WORKSPACE_SHELL.md](https://github.com/stein2nd/xcode-common-specs/blob/main/docs/WORKSPACE_SHELL.md)。ファイル対応は [COMMON_SPEC.md §4](https://github.com/stein2nd/xcode-common-specs/blob/main/docs/COMMON_SPEC.md)。  
> **関連:** [architecture.md §4](architecture.md#4-ワークスペースシェル-protocol-oriented-ui--architecture-s4)、[ux_flows_spec.md](ux_flows_spec.md)、CozyBrew [ux_flows_spec.md](https://github.com/stein2nd/s2j-cozy-brew/blob/main/docs/ux_flows_spec.md)。

---

## 1. 設計原則 `{@workspace-shell-spec:s1}`

| 原則 | 内容 |
| --- | --- |
| **2層** | (1) **ナビゲーションの状態機械** — どのエコシステムタブ・どのサイドバー項目か (エコシステム非依存のシェル) (2) **コンテンツ供給** — Warnings / Environment / Installed … の中身 (**エコシステム依存**) |
| **Swift 的抽象** | 伝統的な抽象クラス階層は使わない。**プロトコル** + `@ViewBuilder` + (必要なら) プロトコル拡張のデフォルト実装 |
| **View** | 構造体。共通骨格は `MainWorkspaceShell`、差分は `EcosystemWorkspaceProviding` 実装 |
| **状態の正本** | 横断状態 (選択エコシステム、Maintenance バナー、ワークスペースログ) は `AppModel`。画面プロトコルには **`WorkspaceContext`** (読取 + コマンド入口) を渡す |
| **CLUI** | overlay / ncu 等は **再実装しない**。具体コマンドは Adapter + 各 setup リポジトリ正本 |

将来の **Ruby / Java / Python** 等の Global Setup CLUI も、同じ `EcosystemWorkspaceProviding` 差し替えで追加します (v1は npm / Composer)。

---

## 2. ルート・ナビゲーション (上段) `{@workspace-shell-spec:s2}`

### 2.1. 目的 `{@workspace-shell-spec:s2-1}`

ユーザーが **「いまどのエコシステムを見たいか」** を一枚の択一コントロールで伝えます。

### 2.2. v1の項目 `{@workspace-shell-spec:s2-2}`

| タブ | 表示名 (例) | 挙動 |
| --- | --- | --- |
| **TOP** | Overview / ダッシュボード | 横断 **ダッシュボード** ([ux_flows_spec §3](ux_flows_spec.md))。brew / npm / Composer **別行**、合算なし |
| **Homebrew** | Homebrew / brew | **S2J Cozy Brew を起動** (§7)。アプリケーション内に Cakebrew 相当の brew GUI は **持たない** |
| **npm** | npm global | `MainWorkspaceShell` + `NpmWorkspaceUI` |
| **Composer** | Composer global | 同上 + `ComposerWorkspaceUI` |

* コントロール形式: **Segmented control 相当の択一トグル** (radio 挙動)。エコシステム追加時はタブを増やす。
* **TOP とワークスペースの関係:** 起動時は TOP。npm / Composer タブ選択でワークスペース画面に遷移 (ダッシュボードとワークスペースの統合は **同一ウィンドウ内タブ切替** が v1推奨)。

### 2.3. ベストプラクティス `{@workspace-shell-spec:s2-3}`

| 観点 | 採用 |
| --- | --- |
| brew 操作 | **委譲** — [S2J CozyBrew](https://github.com/stein2nd/s2j-cozy-brew) (Cakebrew 等の第三者 brew GUI は本製品の対象外) |
| ダッシュボード | TOP に集約。ルートタブは **エコシステム選択** であり、メンテナンス行の代替ではない |
| 深リンク | Security 等の brew 詳細は `s2j-cozy-brew://` **送信のみ** ([maintenance-store-npm-composer-decision.md §6.3](maintenance-store-npm-composer-decision.md)) |
| 将来タブ | Ruby / Java / Python 用 Global Setup を追加するとき、同型のタブ + `EcosystemWorkspaceProviding` 実装を1つ追加 |

---

## 3. メイン・ワークスペース・レイアウト `{@workspace-shell-spec:s3}`

Cozy Brew `MainWorkspaceShell` と同型の **二段ナビゲーション + 詳細** です (npm / Composer タブ選択時)。横断対応表は [xcode-common-specs COMMON_SPEC.md §4](https://github.com/stein2nd/xcode-common-specs/blob/main/docs/COMMON_SPEC.md)。

### 3.1. サブ・ナビゲーション (左、`S2J Source List`) `{@workspace-shell-spec:s3-1}`

| 項目 | 仕様 |
| --- | --- |
| コンポーネント | [S2J Source List](https://github.com/stein2nd/s2j-source-list) — CozyBrew 同様 **幅リサイズ可能** |
| セクション (v1案) | Warnings / Environment / Security / Installed packages (子: Installed / Outdated / History) / Catalog |
| バッジ | CozyBrew 同様、対象セクションに件数。色、VoiceOver は CozyBrew を踏襲 ([design_spec.md](design_spec.md)) |
| 遅延取得 | **Security** / **Catalog** 選択時 (CozyBrew 同様) に最新件数・集計を **その都度 refresh** |

`EcosystemWorkspaceProviding.makeSidebarSections()` が **表示する項目と順序** を決めます (brew タブではワークスペース自体を開かない)。

### 3.2. 詳細ペイン (右) `{@workspace-shell-spec:s3-2}`

* 選択セクションに応じた Pane を表示。レイアウト、余白、GroupBox は **CozyBrew 踏襲**。
* 下部 **ワークスペースログ** は [ux_flows_spec §4.3](ux_flows_spec.md) (エコシステム別保持)。

### 3.3. アプリケーション全体 (エコシステム非依存) `{@workspace-shell-spec:s3-3}`

| 画面 | 仕様 |
| --- | --- |
| **About** | [S2J About Window](https://github.com/stein2nd/s2j-about-window) — CozyBrew 同型 |
| **Settings** (将来) | 一般 / 移行 (エコシステム別 `*PaneProviding`) / プライバシー |

---

## 4. シェル手順 (固定順序) `{@workspace-shell-spec:s4}`

`MainWorkspaceShell` が **常に** 踏む順序です。Adapter が勝手に画面遷移しない。

1. ルートタブ変更 → brew なら CozyBrew 起動して終了 (§7)
2. npm / Composer タブ → `WorkspaceContext` を束ねた `Provider` を選択
3. サイドバー描画 ← `Provider.makeSidebarSections()`
4. ユーザーがセクション選択
5. `await Provider.onSelect(section)` (バッジ・件数の遅延 refresh)
6. `Provider.pane(for: section, context:)` で詳細ペイン構築
7. 操作完了時は AppModel 経由でログ、Store 更新 (既存 `Coordinator`)

---

## 5. プロトコル一覧 (契約名) `{@workspace-shell-spec:s5}`

実装モジュール: `CLIManagerUIComponents` (v1は同一 SPM 内。中期で UI 専用 SPM 化は任意)。

### 5.1. エコシステム単位 `{@workspace-shell-spec:s5-1}`

```swift
/// ルートナビゲーションの1エントリ (npm / composer / 将来 Ruby 等)
protocol EcosystemWorkspaceProviding {
    var ecosystem: Ecosystem { get }
    var rootTabTitle: String { get }

    func makeSidebarSections() -> [WorkspaceSidebarSection]
    func badges(for section: WorkspaceSidebarSection) -> SidebarBadge?
    func onSelect(section: WorkspaceSidebarSection) async
    @ViewBuilder func pane(for section: WorkspaceSidebarSection, context: WorkspaceContext) -> some View
}
```

* **npm:** `NpmWorkspaceUI`
* **Composer:** `ComposerWorkspaceUI`
* **Homebrew:** プロトコル実装は **不要** (起動のみ §7)

### 5.2. 画面単位 (Pane) — 必要に応じ分割 `{@workspace-shell-spec:s5-2}`

大きくなった Pane は次のような **小プロトコル** に分割してかまいません (すべて `EcosystemWorkspaceProviding` 実装内から呼ぶ)。

| プロトコル (概念名) | 担当画面 |
| --- | --- |
| `WarningsPaneProviding` | Warnings |
| `EnvironmentPaneProviding` | Environment (Detection / Version / config / paths / CLI data / Shortcuts) |
| `SecurityPaneProviding` | Security (audit 表示) |
| `InstalledPaneProviding` | Installed |
| `OutdatedPaneProviding` | Outdated |
| `HistoryPaneProviding` | History |
| `CatalogPaneProviding` | Catalog (§9) |

### 5.3. `WorkspaceContext` `{@workspace-shell-spec:s5-3}`

| 提供 | 内容 |
| --- | --- |
| 読取 | 選択 setup profile、一覧行、`MaintenanceSnapshotReader` のスライス、busy フラグ |
| 命令 | Refresh、upgrade、uninstall、audit 再取得 — **AppModel または UseCase に委譲** |

### 5.4. `MainWorkspaceShell` `{@workspace-shell-spec:s5-4}`

npm / Composer タブで **`MainWorkspaceShell`** が手順 §4を実装します (`GlobalEcosystemWorkspaceProvider` + `WorkspaceSharedUI`)。Cozy Brew は同名シェルで骨格をそろえています ([xcode-common-specs COMMON_SPEC.md §4](https://github.com/stein2nd/xcode-common-specs/blob/main/docs/COMMON_SPEC.md))。

---

## 6. セクション別契約 (画面) `{@workspace-shell-spec:s6}`

「抽象クラス ◯◯ 画面」に相当する **表示責務** です。見た目は CozyBrew 踏襲、データはエコシステム Provider が供給します。

### 6.1. Warnings `{@workspace-shell-spec:s6-1}`

* npm / Composer: CLUI `check` 由来の警告・診断を表示。
* **brew:** 本アプリケーションでは **doctor UI を持たない** — TOP 行または CozyBrew 起動。

### 6.2. Environment `{@workspace-shell-spec:s6-2}`

CozyBrew `BrewEnvironmentView` と **同じ情報設計** (サブブロック):

| ブロック | npm / Composer の中身 (例) |
| --- | --- |
| Detection | `global-npm` / `global-composer` の有無、PATH |
| Version | `node` / `php` / `composer` (検出できれば) |
| config | setup ディレクトリ、環境変数サマリ |
| paths | `GLOBAL_*_SETUP_DIR`、`COMPOSER_HOME` |
| CLI data | list / check の直近サマリ |
| Shortcuts | 「ターミナルで ◯◯ config」— コマンド文字列は Provider が生成 |

### 6.3. Security `{@workspace-shell-spec:s6-3}`

* **brew vulns UI:** CozyBrew 正本 — 本アプリケーションは **再実装しない** (TOP 行 + 起動 / URL)。
* npm: `npm audit` JSON を表形式またはツリーで表示。
* Composer: `composer audit` JSON を表形式またはツリーで表示。

### 6.4. Installed / Outdated / History `{@workspace-shell-spec:s6-4}`

* CozyBrew 型の一覧行 (`GlobalPackageRow`)、確認ダイアログ、Upgrade / Uninstall ([ux_flows_spec §4](ux_flows_spec.md))。
* History: `GlobalOperationHistoryStore` (v1 `npm` / `Composer` のみ)。

### 6.5. Catalog — 公式レジストリ参照 `{@workspace-shell-spec:s6-5}`

#### 6.5.1. 方針 `{@workspace_shell_spec:s6-5-1}`

npm / Composer の「カタログ」は Homebrew の Formula カタログとは **別物** です。v1は **公式公開サイトへの匿名 read-only アクセス** を正とします。

| エコシステム | 公式ディレクトリ | 備考 |
| --- | --- | --- |
| npm | [npmjs.com](https://www.npmjs.com/) | パッケージ検索・公開情報。認証不要の閲覧 |
| Composer | [Packagist](https://packagist.org/) | 同上 |

#### 6.5.2. UI 形態 (v1推奨) `{@workspace_shell_spec:s6-5-2}`

| 方式 | 採用 |
| --- | --- |
| **A. アルファベット・タブ + 件数バッジ** | CozyBrew Catalog と同じ **ナビゲーション思想**。中身は下記 B または C |
| **B. 組込み Web 表示** | `WKWebView` 等で公式 URL を表示 (Cookie / ログインは要求しない) |
| **C. 外部ブラウザ** | セクションごとに `openURL` で npm / Packagist を開く (実装が最も単純) |

v1実装は **C または B** を選択可能。いずれも **レジストリ API キーやプライベート feed は範囲外**。

#### 6.5.3. バッジ `{@workspace_shell_spec:s6-5-3}`

* セクション選択時に **遅延 refresh** (§4 `手順5`)。
* **サイドバー Catalog (Packages):** `CatalogPageRange` 各ページ件数の **合計** と一致させる (Composer は Packagist `list.json` ロード後の全件をページ分割した合計)。表示は `SourceListCountBadgeFormat` で10,000未満はロケール付き整数、10,000以上は `478K` 等のコンパクト表記 (Cozy Brew 共通)。
* npm Catalog: v1は検索結果の件数または簡易集計。中期でレジストリ API の軽量検索に拡張。

#### 6.5.5. ページバー (アルファベット区分) `{@workspace_shell_spec:s6-5-5}`

* `CatalogPageRangeBar` (`WorkspaceSharedUI`): `LazyVGrid` + `GridItem(.adaptive(...))` でウィンドウ幅に応じて `[A – E]` … `[6 – 0]` チップを折り返す (Cozy Brew と同一実装)。

#### 6.5.4. 非目標 `{@workspace_shell_spec:s6-5-4}`

* Homebrew Formulae / Casks カタログの逆輸入 (→ CozyBrew)。
* レジストリへの **publish** や認証付き操作。

---

## 7. Homebrew タブ — CozyBrew 起動 `{@workspace-shell-spec:s7}`

| 項目 | 仕様 |
| --- | --- |
| 操作 | **S2J Cozy Brew.app** を起動 (`CozyBrewLinking.openCozyBrewApp()` — Bundle ID または `/Applications/S2J Cozy Brew.app`、旧名 `CozyBrew.app` フォールバック)。未検出時はアラート → [インストール手順](https://github.com/stein2nd/s2j-cozy-brew#installation) |
| 非目標 | brew ワークスペース、サイドバー、`mergeBrewAxis` を CLI Manager 内に再現しない |
| 併用 | TOP ダッシュボードは `slices.brew` を **読取のみ** 表示。Security 行タップでも URL / 起動可 (既存 P5) |

---

## 8. 競合・代替ツール `{@workspace_shell_spec:s8}`

CLI Manager は **特定 CLUI 実装を自動検出して乗り換える** ことは v1スコープ外です。PATH 上の `global-npm` / `global-composer` を前提とします。

| 系統 | S2J 正本 CLUI / GUI | 第三者 (参考) |
| --- | --- | --- |
| Homebrew | S2J CozyBrew | [Cakebrew](https://github.com/brunophilipe/Cakebrew) 等 |
| npm global | [global-npm-setup](https://github.com/stein2nd/global-npm-setup) | 他ツールあり得る — **本 GUI は S2J CLUI を前提** |
| Composer global | [global-composer-setup](https://github.com/stein2nd/global-composer-setup) | 同上 |

---

## 9. 実装ロードマップ (ドキュメント ↔ コード) `{@workspace_shell_spec:s9}`

進捗は [status.md](status.md) を正本とします。

| 段階 | 内容 | 状態 |
| --- | --- | --- |
| D0 | 本仕様 + [architecture.md §4](architecture.md#4-ワークスペースシェル-protocol-oriented-ui--architecture-s4) + ux 同期 | 本コミット |
| D1 | `EcosystemWorkspaceProviding` + `WorkspaceContext` 型の導入 | 未 |
| D2 | `WorkspaceView` の Installed / Outdated を `pane(for:)` 化 | 未 |
| D3 | ルートタブ + brew 起動専用フロー | 未 |
| D4 | Environment / Catalog (§6.5.) | 未 |
