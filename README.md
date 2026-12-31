# S2J CLI Manager

[![License: GPL v3](https://img.shields.io/badge/License-GPL%20v3-blue.svg)](https://www.gnu.org/)
[![Xcode](https://img.shields.io/badge/Xcode-27.2%2B-blue?logo=Xcode&logoColor=white)](https://developer.apple.com/xcode/)
[![Swift](https://img.shields.io/badge/Swift-6.3-blue?logo=Swift&logoColor=white)](https://www.swift.org)
[![macOS](https://img.shields.io/badge/macOS-15.0%2B-blue?logo=Apple&logoColor=white)](https://www.apple.com/macos/)

## Description

<!-- 
S2J CLI Manager is a macOS SwiftUI application for **global npm** and **global Composer**. It allows you to check for updates, perform updates, and conduct security audits via a GUI, while limiting the application’s role to simply calling the official CLI tools for each ecosystem ([global-npm-setup](https://github.com/stein2nd/global-npm-setup) / [global-composer-setup](https://github.com/stein2nd/global-composer-setup)) via child processes, and does not redefine manifests or overlay rules within this application.
 -->

S2J CLI Manager は、**グローバル npm** と **グローバル Composer** 向けの macOS SwiftUI アプリケーションです。鮮度確認、更新、セキュリティ監査を GUI で行い、各エコシステムの正本 CLUI ([global-npm-setup](https://github.com/stein2nd/global-npm-setup) / [global-composer-setup](https://github.com/stein2nd/global-composer-setup)) を子プロセスで呼び出すだけにとどめ、マニフェストや overlay 規則を本アプリケーション内で再定義しません。

<!-- 
The official implementation of **Homebrew** and its upgrade functionality resides in the sister application **[S2J Cozy Brew](https://github.com/stein2nd/s2j-cozy-brew)**; the CLI Manager does not execute `brew` itself, but instead displays **`slices.brew` from the shared Maintenance Store in read-only mode** on the dashboard. When working with Homebrew, launch Cozy Brew or navigate to `s2j-cozy-brew://open/security`, for example.
 -->

**Homebrew** の実行、Upgrade の正本は姉妹アプリケーション **[S2J Cozy Brew](https://github.com/stein2nd/s2j-cozy-brew)** にあり、CLI Manager は `brew` を実行せず、共有 Maintenance Store の **`slices.brew` を読取専用** でダッシュボードに表示します。Homebrew で作業するときは Cozy Brew を起動するか、`s2j-cozy-brew://open/security` などで誘導します。

<!-- 
Design and implementation details: [docs/README.md](docs/README.md), implementation status: [docs/status.md](docs/status.md), change log: [CHANGELOG.md](CHANGELOG.md)
 -->

設計・実装の詳細: [docs/README.md](docs/README.md)、実装状況: [docs/status.md](docs/status.md)、変更履歴: [CHANGELOG.md](CHANGELOG.md)

### [S2J Cozy Brew](https://github.com/stein2nd/s2j-cozy-brew) との関係

<!-- 
* **Role**: **S2J Cozy Brew** is a GUI specifically for **Homebrew** (ported from [Cakebrew](https://github.com/brunophilipe/Cakebrew)). **[S2J CLI Manager](https://github.com/stein2nd/s2j-cli-manager)** is a sister app for a **multi-ecosystem**-compatible CLI tool (which, in addition to npm and Composer, provides guidance for Homebrew operations without requiring you to run `brew` on its own). 
* **Common Foundation**: Both apps comply with [xcode-common-specs COMMON_SPEC](https://github.com/stein2nd/xcode-common-specs/blob/main/docs/COMMON_SPEC.md) and share libraries ([S2J Source List](https://github.com/stein2nd/s2j-source-list), [S2J About Window](https://github.com/stein2nd/s2j-about-window), and the [S2J Maintenance Store](https://github.com/stein2nd/s2j-maintenance-store) under the App Group **`group.com.s2j.maintenance`**).
* **UI Framework**: Both S2J Cozy Brew and the CLI Manager adopt the **Workspace Shell** pattern for their main windows (`MainWorkspaceShell` → sidebar + details pane — [docs/workspace_shell_spec.md](docs/workspace_shell_spec.md)). However, since Cozy Brew is a Homebrew-only system, it **does not have** a root tab (TOP / npm / Composer). Only CLI Manager has the top-level root navigation **TOP / Homebrew / npm / Composer** and features ecosystem-specific providers — [docs/workspace_shell_spec.md](docs/workspace_shell_spec.md)).
* **Maintenance Store**: Based on the `maintenance-snapshot.json` file on the same Mac, Cozy Brew is responsible for updating **`slices.brew`**, while the CLI Manager is responsible for updating **`npm` / `composer`** (the rows are also separated on the dashboard - [docs/maintenance-sharing-spec.md](docs/maintenance-sharing-spec.md)).
* **Deep Links**: You can open **S2J Cozy Brew** (`/Applications/S2J Cozy Brew.app`, or Bundle ID `com.s2j.CozyBrew`) or **`s2j-cozy-brew://open/security`** from CLI Manager. Cozy Brew will receive the corresponding URL.
* **App Group**: Both applications require the `group.com.s2j.maintenance` entitlement (instructions: [docs/apple-developer-app-group-setup.md](docs/apple-developer-app-group-setup.md)).
 -->

* **役割分担**: **S2J Cozy Brew** は **Homebrew** 専用の GUI です ([Cakebrew](https://github.com/brunophilipe/Cakebrew) から移植されました)。**[S2J CLI Manager](https://github.com/stein2nd/s2j-cli-manager)** は、**マルチエコシステム** 対応の CLI ツール (npm / Composer に加え、`brew` を単独で実行することなく、Homebrew の操作をガイド) の姉妹アプリケーションです。
* **共通基盤**: 両アプリケーションとも [xcode-common-specs COMMON_SPEC](https://github.com/stein2nd/xcode-common-specs/blob/main/docs/COMMON_SPEC.md) に準拠しており、ライブラリを共有しています ([S2J Source List](https://github.com/stein2nd/s2j-source-list)、[S2J About Window](https://github.com/stein2nd/s2j-about-window)、App Group **`group.com.s2j.maintenance`** 配下の [S2J Maintenance Store](https://github.com/stein2nd/s2j-maintenance-store))。
* **UI フレームワーク**: S2J Cozy Brew と CLI Manager の両方とも、メインウィンドウに、**Workspace Shell** パターンを採用しています (`MainWorkspaceShell` → サイドバー + 詳細ペイン — [docs/workspace_shell_spec.md](docs/workspace_shell_spec.md))。ただし、Cozy Brew は、Homebrew 専用のシステムであるため、ルートタブ (TOP / npm / Composer) は **ありません**。CLI Manager だけが上段に **TOP / Homebrew / npm / Composer** のルートナビゲーションを持ち、エコシステム別 Provider — [docs/workspace_shell_spec.md](docs/workspace_shell_spec.md)) を有します。
* **Maintenance Store**: 同一 Mac 上の `maintenance-snapshot.json` にもとづき、Cozy Brew は **`slices.brew`** の更新を担当し、CLI Manager は **`npm` / `composer`** の更新を担当します (ダッシュボード上でも行が分離されている - [docs/maintenance-sharing-spec.md](docs/maintenance-sharing-spec.md))。
* **ディープリンク**: CLI Manager から S2J Cozy Brew 本体 (`/Applications/S2J Cozy Brew.app`、Bundle ID 解決可) や **`s2j-cozy-brew://open/security`** を開けます。Cozy Brew 側は当該 URL を受信します。
* **App Group**: 両アプリケーションに `group.com.s2j.maintenance` の Entitlements が必要です (手順: [docs/apple-developer-app-group-setup.md](docs/apple-developer-app-group-setup.md))。

## Features

<!-- 
* **Cross-Platform Dashboard (TOP)**: Displays Homebrew (Store—read-only), npm, and Composer on **separate lines**. The number of vulnerabilities and outdated packages **is not aggregated**.
* **Root Navigation**: TOP, **Homebrew** (launches Cozy Brew only — does not open the brew workspace within this application), **npm**, **Composer**.
* **npm / Composer Workspace**: The sidebar displays the [S2J Source List](https://github.com/stein2nd/s2j-source-list). The Installed / Outdated / Warnings / Environment / Catalog / Security (audit) panes are provided by `MainWorkspaceShell` + `EcosystemWorkspaceProviding` ([docs/ux_flows_spec.md](docs/ux_flows_spec.md)). 
* **Adapter**: Runs `global-npm` / `global-composer` as child processes. For security, use `npm audit --json` / `composer audit` as the authoritative source and merge the results into the Store’s npm / Composer slices. 
* **Maintenance Store**: `S2JMaintenanceStore` (external SPM). `slices.brew` is read-only; `slices.npm` / `slices.composer` are merged during a refresh. Verified baseline based on `user-state.json` ([docs/maintenance-store-npm-composer-decision.md](docs/maintenance-store-npm-composer-decision.md)). 
* **Catalog**: [npmjs.com](https://www.npmjs.com/) / anonymous read-only reference to [Packagist](https://packagist.org/). Initial letter page bar (`A–E` …, `LazyVGrid` line breaks), sidebar badges (total pages and large numbers displayed in compact notation, e.g., `478K`).
* **Single Instance**: When launched twice, brings the existing window to the foreground ([COMMON_SPEC §2–3](https://github.com/stein2nd/xcode-common-specs/blob/main/docs/COMMON_SPEC.md)).
* **Localization**: English and Japanese — follows macOS’s **Preferred Language** (`CLIManagerL10n` + `Localizable.strings`). After updating the en version, run `npm run l10n:sync-ja`.
* **About / License**: [S2J About Window](https://github.com/stein2nd/s2j-about-window) `AboutView`, localized panel copy via `CLIManagerL10n` (including acknowledgements guidance); bundled `AppIcon` (Hub + Node — [docs/design_spec.md](docs/design_spec.md)).
* **Swift Package**: Reusable as the following four libraries.
 -->

* **横断ダッシュボード (TOP)**: Homebrew (Store 読取のみ) / npm / Composer を **別行** で表示。脆弱性、Outdated 件数は **合算しません**。
* **ルートナビゲーション**: TOP、**Homebrew** (Cozy Brew 起動のみ — 本アプリケーション内 brew ワークスペースは開かない)、**npm**、**Composer**。
* **npm / Composer ワークスペース**: サイドバーは [S2J Source List](https://github.com/stein2nd/s2j-source-list)。Installed / Outdated / Warnings / Environment / Catalog / Security (audit) ペインを `MainWorkspaceShell` + `EcosystemWorkspaceProviding` で提供 ([docs/ux_flows_spec.md](docs/ux_flows_spec.md))。
* **Adapter**: `global-npm` / `global-composer` を子プロセス実行。セキュリティは `npm audit --json` / `composer audit` を正本とし、結果を Store の npm / Composer スライスに merge。
* **Maintenance Store**: `S2JMaintenanceStore` (外部 SPM)。`slices.brew` は読取、`slices.npm` / `slices.composer` は Refresh 時に merge。`user-state.json` による確認済み baseline ([docs/maintenance-store-npm-composer-decision.md](docs/maintenance-store-npm-composer-decision.md))。
* **Catalog**: [npmjs.com](https://www.npmjs.com/) / [Packagist](https://packagist.org/) への匿名 read-only 参照。先頭文字ページバー (`A–E` …、`LazyVGrid` 折り返し)、サイドバーバッジ (ページ合計・大件数は `478K` 等のコンパクト表記)。
* **シングル・インスタンス**: 二重起動時は既存ウィンドウを前面化 ([COMMON_SPEC §2–3](https://github.com/stein2nd/xcode-common-specs/blob/main/docs/COMMON_SPEC.md))。
* **ローカライズ**: 英語・日本語 — macOS **優先する言語** に追従 (`CLIManagerL10n` + `Localizable.strings`)。en 更新後は `npm run l10n:sync-ja`。
* **About / License**: [S2J About Window](https://github.com/stein2nd/s2j-about-window) の `AboutView`。About 本文は `CLIManagerL10n` (製品説明と謝辞／`ACKNOWLEDGEMENTS.md` の案内)。バンドル `AppIcon` (ハブ + ノード — [docs/design_spec.md](docs/design_spec.md))。
* **Swift Package**: 下記4ライブラリとして再利用可能。

### Things deliberately choose not to have (The line between CLI Manager and Cozy Brew)

<!-- 
| Item | Responsible |
| --- | --- |
| Running `brew`, Installing/Upgrading Formulas/Casks | [S2J Cozy Brew](https://github.com/stein2nd/s2j-cozy-brew) |
| Retrieve `brew doctor` / `brew vulns` results and merge them into `slices.brew` | Cozy Brew |
| Homebrew catalog `formulae.brew.sh` | Cozy Brew |
| Redefine the CLUI manifest | Each global-*-setup repository |
 -->

| 項目 | 担当 |
| --- | --- |
| `brew` 実行、Formula/Cask の Install / Upgrade | [S2J Cozy Brew](https://github.com/stein2nd/s2j-cozy-brew) |
| `brew doctor` / `brew vulns` の取得と `slices.brew` への merge | Cozy Brew |
| Homebrew カタログ `formulae.brew.sh` | Cozy Brew |
| CLUI マニフェストの再定義 | 各 global-*-setup リポジトリ |

## License

<!-- 
This project is licensed under the GPL v3.0 or later. For details, please refer to the [LICENSE](LICENSE) file.
 -->

本プロジェクトは **GPL-3.0-or-later** です。詳細は [LICENSE](LICENSE) を参照してください。

## Support and Contact

<!-- 
For support, feature requests, or bug reports, please visit the [GitHub Issues](https://github.com/stein2nd/s2j-cli-manager/issues) page.
 -->

サポート、機能リクエスト、またはバグ報告については、[GitHub Issues](https://github.com/stein2nd/s2j-cli-manager/issues) ページをご覧ください。

---

## Installation

### Requirements

<!-- 
* macOS v15.0 or later
* Xcode v26.5 or later
* Swift v6.3 or later
* Development Build: [XcodeGen](https://github.com/yonaskolb/XcodeGen), Node.js (`npm run lint:*` / for docs-linter)
* Runtime (Production Use):
  * **`global-npm`** / **`global-composer`** must be detectable in the PATH ([global-npm-setup](https://github.com/stein2nd/global-npm-setup) / [global-composer-setup](https://github.com/stein2nd/global-composer-setup))
  * Homebrew operations are handled by **[S2J Cozy Brew](https://github.com/stein2nd/s2j-cozy-brew)** (CLI Manager reads the Store and guides the user through the setup)
  * Dashboard integration: Add the App Group **`group.com.s2j.maintenance`** to both applications ([docs/apple-developer-app-group-setup.md](docs/apple-developer-app-group-setup.md))
 -->

* macOS **15.0**+
* 開発ビルド: [XcodeGen](https://github.com/yonaskolb/XcodeGen)、Node.js (`npm run lint:*` / docs-linter 用)
* 実行時 (製品利用):
  * **`global-npm`** / **`global-composer`** が PATH 上で検出できること ([global-npm-setup](https://github.com/stein2nd/global-npm-setup) / [global-composer-setup](https://github.com/stein2nd/global-composer-setup))
  * Homebrew の操作は **[S2J Cozy Brew](https://github.com/stein2nd/s2j-cozy-brew)** (CLI Manager は Store 読取と起動誘導)
  * ダッシュボード連携: 両アプリケーションに App Group **`group.com.s2j.maintenance`**([docs/apple-developer-app-group-setup.md](docs/apple-developer-app-group-setup.md))

### Building from source

<!-- 
To build the application from source:
 -->

ソースからアプリケーションをビルドするには:

<!-- 
1. Clone the repository:
 -->

1. リポジトリをクローンします:

   ```zsh
   git clone https://github.com/stein2nd/s2j-cli-manager.git
   cd s2j-cli-manager
   ```

<!-- 
2. Dependencies and Xcode Projects:
 -->

2. 依存関係と Xcode プロジェクト:

   ```zsh
   npm install
   npm run xcode:generate
   ```

<!-- 
3. Open it in Xcode and click Run:
 -->

3. Xcode で開いて Run:

   ```zsh
   open s2j-cli-manager.xcodeproj
   ```

<!-- 
   Select the **CLIManagerApp** scheme, then build and run it.
 -->

   スキーム **CLIManagerApp** を選びビルド・実行します。

<!-- 
4. (Optional) Place the Release build in `/Applications`:
 -->

4. (任意) Release ビルドを `/Applications` に配置:

   ```zsh
   npm run install:applications:build
   ```

<!-- 
   If you are using this in conjunction with Cozy Brew, please also install **`S2J Cozy Brew.app`** (`npm run install:applications` in the Cozy Brew repo) per the [Cozy Brew README](https://github.com/stein2nd/s2j-cozy-brew#installation).
 -->

   Cozy Brew と併用する場合は、同様に [Cozy Brew の README](https://github.com/stein2nd/s2j-cozy-brew#installation) に従い **`/Applications/S2J Cozy Brew.app`** をインストールしてください。

### Quality checks (developers)

```zsh
swift test
npm run lint:swift      # SwiftLint / SwiftFormat / Periphery (lint-periphery.sh) + policy scripts
npm run lint:docs
npm run verify:maintenance-app-group   # 署名済みビルドで Store パス確認
```

配布リリースは [docs/dependency_updates.md](docs/dependency_updates.md) のチェックリストに従い、`release:build-distribution` → **`release:check-commit-paths`** でコミット候補を確認 → **`release:before-tag-push`** (`--require-clean`) → タグ・`gh release create` → **`npm run release:upload-github-asset`** で `S2J-CLI-Manager-<version>-macOS.zip` を GitHub Release に添付します。

## Usage

### First launch

<!-- 
1. After launching the application, the **TOP** dashboard opens and retrieves an overview of brew, npm, and Composer from the Maintenance Store.
2. On the **Homebrew** tab, launch Cozy Brew (the `brew` command does not run within this application).
3. On the **npm** / **Composer** tabs, enter each workspace and use the list, update, audit, and catalog features from the sidebar.
 -->

1. アプリケーション起動後、**TOP** ダッシュボードが開き、Maintenance Store から brew / npm / Composer の概要を読みます。
2. **Homebrew** タブでは Cozy Brew を起動します (本アプリケーション内で `brew` は走りません)。
3. **npm** / **Composer** タブで各ワークスペースに入り、サイドバーから一覧、更新、audit、カタログを利用します。

### Typical workflow with Cozy Brew

<!-- 
1. In Cozy Brew, refresh “Outdated / Warnings / **Security**” (`brew vulns`) → `slices.brew` will be updated.
2. Check the Homebrew row on the CLI Manager's TOP page (the number of entries is the **canonical** count from Cozy Brew).
3. For npm and Composer entries, use the CLI Manager’s Refresh function to update `slices.npm` and `slices.composer`.
4. For details on Homebrew vulnerabilities, go to Cozy Brew (using the `open/security` URL if necessary) from the dashboard or the **Homebrew** tab.
 -->

1. Cozy Brew で Outdated / Warnings / **Security** (`brew vulns`) を Refresh → `slices.brew` が更新されます。
2. CLI Manager の TOP で Homebrew 行を確認 (件数は Cozy Brew 由来の **canonical**)。
3. npm / Composer 行は CLI Manager の Refresh で `slices.npm` / `slices.composer` を更新。
4. Homebrew の脆弱性詳細はダッシュボードまたは **Homebrew** タブから Cozy Brew (必要なら `open/security` URL) に。

## Swift Package

<!-- 
Example of using only the library from another project:
 -->

他プロジェクトからライブラリのみ使う場合の例:

```swift
dependencies: [
    .package(url: "https://github.com/stein2nd/s2j-cli-manager.git", branch: "main")
]
```

<!-- 
The macOS application itself is the **CLIManagerApp** target (`project.yml` + XcodeGen).
 -->

macOS アプリケーション本体は **CLIManagerApp** ターゲット (`project.yml` + XcodeGen) です。

<!-- 
| Product | Overview |
| --- | --- |
| `CLIManagerCore` | Shared types, Catalog page ranges, etc. |
| `CLIManagerAdapters` | `global-npm` / `global-composer` / registry clients |
| `CLIManagerMaintenance` | Dashboard rows, Store merge, Cozy Brew integration |
| `CLIManagerUIComponents` | `RootShellView` / `MainWorkspaceShell` / Workspace UI |
 -->

| Product | 概要 |
| --- | --- |
| `CLIManagerCore` | 共有型、Catalog ページ範囲など |
| `CLIManagerAdapters` | `global-npm` / `global-composer` / registry クライアント |
| `CLIManagerMaintenance` | ダッシュボード行、Store merge、Cozy Brew 連携 |
| `CLIManagerUIComponents` | `RootShellView` / `MainWorkspaceShell` / ワークスペース UI |

## Related repositories

<!-- 
| Repository | Relationship |
| --- | --- |
| [s2j-cozy-brew](https://github.com/stein2nd/s2j-cozy-brew) | Homebrew GUI, canonical version of `slices.brew` |
| [s2j-maintenance-store](https://github.com/stein2nd/s2j-maintenance-store) | Shared `maintenance-snapshot.json` schema, Merger |
| [global-npm-setup](https://github.com/stein2nd/global-npm-setup) | Official `global-npm` CLUI |
| [global-composer-setup](https://github.com/stein2nd/global-composer-setup) | `global-composer` CLUI master |
| [xcode-common-specs](https://github.com/stein2nd/xcode-common-specs) | S2J Common SPEC |
 -->

| リポジトリ | 関係 |
| --- | --- |
| [s2j-cozy-brew](https://github.com/stein2nd/s2j-cozy-brew) | Homebrew GUI、`slices.brew` の正本 |
| [s2j-maintenance-store](https://github.com/stein2nd/s2j-maintenance-store) | 共有 `maintenance-snapshot.json` スキーマ、Merger |
| [global-npm-setup](https://github.com/stein2nd/global-npm-setup) | `global-npm` CLUI 正本 |
| [global-composer-setup](https://github.com/stein2nd/global-composer-setup) | `global-composer` CLUI 正本 |
| [xcode-common-specs](https://github.com/stein2nd/xcode-common-specs) | S2J 共通 SPEC |
