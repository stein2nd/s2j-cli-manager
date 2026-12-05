# S2J CLI Manager — 依存モジュールの更新

本リポジトリでは、用途の異なる2系統の依存を管理します。

| 種別 | 定義ファイル | ロックファイル | 取得先 (npm の `node_modules` 相当) |
| --- | --- | --- | --- |
| ドキュメント lint (npm) | `package.json` | `package-lock.json` | `node_modules/` |
| Swift ライブラリ (SPM) | `Package.swift` | `Package.resolved` | `.build/` (通常は Git 管理外) |

Xcode プロジェクト利用時は、ルートの `Package.resolved` に加え、下記もそろえます (P0で `project.yml` 整備後)。

* `s2j-cli-manager.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved`

---

## CLI Manager の開発用 npm スクリプト (抜粋) `{@dependency_updates:s-cli-manager-npm}`

| スクリプト | 用途 |
| --- | --- |
| `npm run lint:docs` | `@s2j/docs-linter` — `docs/**/*.md` 等 |
| `npm run docs:heading-tags` | `scripts/apply-heading-tags.py` |
| `npm run xcode:generate` | `project.yml` から `s2j-cli-manager.xcodeproj` を再生成 |
| `npm run lint:swift` | `xcode:generate` → SwiftLint → SwiftFormat → Periphery |
| `npm run lint:build` | `xcodebuild build` (`CLIManagerApp`、署名なしビルド) |
| `npm run version:sync` | `package.json` の `version` / `buildNumber` → `project.yml`・`Info.plist` → `xcodegen` |
| `npm run version:check` | 上記が同期済みか確認 (CI: `swift-quality.yml`) |
| `npm run version:bump-build` | `buildNumber` を +1してから `version:sync` 相当 |
| `npm run ack:doctor` / `ack:generate` | `@s2j/acknowledgements` |
| `npm run release:after-spm-update` | SPM 更新後: `swift:ncu` → `xcode:generate` → `lint:build` |
| `npm run release:before-release-build` | Xcode **Release Build** の直前 |
| `npm run release:after-release-build` | Release ビルド後: `ack:doctor` → `ack:generate` |
| `npm run release:build-distribution` | 配布一式: `build:release` → `ack:doctor` → `ack:generate` |
| `npm run release:before-tag-push` | `git tag` / GitHub Release の直前 |
| `npm run release:package-zip` | `build/DerivedData` の Release `.app` を `S2J-CLI-Manager-<version>-macOS.zip` に zip 化 |
| `npm run release:upload-github-asset` | 上記 zip を **同バージョン**の GitHub Release に添付 (`gh release upload`) |
| `npm run build:release` | Release を `build/DerivedData` にビルドのみ |
| `npm run swift:ncu` / `swift:install` | SPM pin 確認・`Package.resolved` 更新 ([scripts/swift-deps.sh](../scripts/swift-deps.sh)) |

---

## バージョン番号の正本 (CLIManagerApp) `{@dependency_updates:s-climanagerapp}`

| 項目 | 正本 | 備考 |
| --- | --- | --- |
| 表示バージョン (`MARKETING_VERSION`) | `package.json` → `version` | SemVer |
| ビルド (`CURRENT_PROJECT_VERSION`) | `package.json` → `buildNumber` | 配布物を出すたびに更新 |
| Run Number | **使わない** | CozyBrew と同じ方針 |

`npm run version:sync` は [scripts/sync-app-version.mjs](../scripts/sync-app-version.mjs) が実行します。**SPM (Maintenance Store):** [Package.swift](../Package.swift) / [project.yml](../project.yml) で `s2j-maintenance-store` を revision `ee037e154dc7f3733dd8fbc106b1f76b5217f6a1` (`v0.0.1`) にピン。ロックは [Package.resolved](../Package.resolved)。

**リリースチェックリスト (配布用)**

1. 依存: npm は `ncu` / `ncu -u` → `npm install`。SPM は `swift:ncu` → `swift:ncu:update` → `swift:install` → **`npm run release:after-spm-update`**
2. バージョン: `package.json` の `version` / `buildNumber` を更新 (`version:bump-build` 可)
3. 同期: `npm run version:sync`
4. 品質: `npm run lint:docs`、`npm run lint:swift`
5. 配布ビルド: **`npm run release:before-release-build`** のあと **`npm run release:build-distribution`** (または `build:release` → **`npm run release:after-release-build`**)
6. `ACKNOWLEDGEMENTS.md` が変わったらコミットに含める → Run でスモーク
7. 公開前: CHANGELOG 追記 → commit → **`npm run release:before-tag-push`** → `git push` → `git tag v*` → `git push origin v*` → **`gh release create v*`**
8. **`npm run release:upload-github-asset`** — 手順5の Release `.app` を zip し、同じタグの GitHub Release に添付 (notarize は別途)

`npm run ack:generate` は Syft が Release `.app` の `CFBundleShortVersionString` を SBOM に載せるため、生成のあと **`scripts/sync-ack-host-from-package.mjs`** で Components 表のホスト行 Version を `package.json` の `version` に上書きします (`ack.config.json` の `pipeline.noticeProductName` が行名の正本)。

---

## 署名 (Team / Configuration) `{@dependency_updates:s-team-configuration}`

[CozyBrew dependency_updates.md §署名](https://github.com/stein2nd/s2j-cozy-brew/blob/main/docs/dependency_updates.md) と同型を推奨します。

* **正本:** `project.yml` の `DEVELOPMENT_TEAM`、`CODE_SIGN_STYLE: Automatic`
* **App Group:** `group.com.s2j.maintenance` を CLI Manager Entitlements に付与 (CozyBrew と同一 Team)。手順は [apple-developer-app-group-setup.md](apple-developer-app-group-setup.md)
* **Framework:** 埋め込み SPM ターゲットは `CODE_SIGNING_ALLOWED: NO`、署名は App の Embed で行う

---

## Periphery (ローカル vs CI) `{@dependency_updates:s-periphery-vs-ci}`

| 環境 | 推奨 |
| --- | --- |
| **ローカル Mac** | PATH 上の Periphery v3.x。`brew install periphery` 可 |
| **GitHub Actions** | [.github/workflows/swift-quality.yml](../.github/workflows/swift-quality.yml) が正本 (Release zip + `DYLD_LIBRARY_PATH`) |

CozyBrew と同様、CI では Homebrew formula の Periphery は非推奨注釈のため Release 直置きを使用します。

CLI Manager の [`.periphery.yml`](../.periphery.yml) では `exclude_targets: [S2JMaintenanceStore]` を指定します。CLI Manager は **brew 専用 merge API** を参照しないため偽陽性となるためです。Store 本体の dead code 検査は **[s2j-maintenance-store](https://github.com/stein2nd/s2j-maintenance-store)** 側の `lint:periphery` が正本です。

---

## npm (`@s2j/docs-linter` など) `{@dependency_updates:s-npm-s2j-docs-linter}`

他 S2J リポジトリと同様、**確認 → 要件更新 → 入れ直し** の順で行います。

1. **更新があるか確認**

   ```zsh
   ncu
   ```

2. **`package.json` のバージョン範囲を最新に更新**

   ```zsh
   ncu -u
   ```

3. **入れ直し**

   ```zsh
   rm -rf node_modules package-lock.json
   npm install
   ```

初回セットアップは `npm install` のみでかまいません。`allowScripts` で `@s2j/docs-linter` を許可してください ([package.json](../package.json))。

---

## SPM (手動) — 現行と P0以降 `{@dependency_updates:s-spm-p0}`

`Package.swift` は現状ひな型です。P0以降の想定依存:

| パッケージ | 用途 | pin の考え方 |
| --- | --- | --- |
| `S2JMaintenanceStore` | Maintenance JSON、Merger SPI | **[s2j-maintenance-store](https://github.com/stein2nd/s2j-maintenance-store) URL + revision 固定** ([decision §5](maintenance-store-npm-composer-decision.md)) |
| `s2j-source-list` | サイドバー | CozyBrew 同様 **`main` 追従** または `from:` — **v2.0.14以降** 推奨 |
| `s2j-about-window` | About | CozyBrew 同様 **`main` 追従** または semver pin |

### 推奨フロー (CozyBrew `swift-deps` 導入前) `{@dependency_updates:s-cozybrew-swift-deps}`

```zsh
# Package.swift に依存を追加したあと
swift package resolve
swift build
# Xcode 利用時
npm run xcode:generate
```

`Package.resolved` をコミットし、Xcode の workspace 側 `Package.resolved` と同期します。CozyBrew の `npm run swift:install` 相当の自動コピーは **P0で `scripts/swift-deps.sh` 導入時** に本章を更新します。

### `S2JMaintenanceStore` pin `{@dependency_updates:s-s2jmaintenancestore-pin}`

* 現行 pin: `ee037e154dc7f3733dd8fbc106b1f76b5217f6a1` (`v0.0.1`)。
* Store API 変更時は [cozybrew-issues-21-22-implementation-memo.md](cozybrew-issues-21-22-implementation-memo.md) と [s2j-maintenance-store CHANGELOG](https://github.com/stein2nd/s2j-maintenance-store/blob/main/CHANGELOG.md) を確認してから pin を上げる。

### Xcode と `Package.swift` の二重管理 `{@dependency_updates:s-xcode-package-swift}`

CozyBrew [dependency_updates §Xcode と Package.swift](https://github.com/stein2nd/s2j-cozy-brew/blob/main/docs/dependency_updates.md) と同じ注意:

| 経路 | 定義 | 備考 |
| --- | --- | --- |
| **CLI / `swift build`** | ルート `Package.swift` (`s2j-maintenance-store` revision pin) | ロック: `Package.resolved` |
| **Xcode / Run** | `project.yml` の `packages:` — **`s2j-maintenance-store` revision pin** → `S2JMaintenanceStore` (`Package.swift` と同一)。`s2j-source-list` / `s2j-about-window` も `packages:` | CI (`lint:swift`) で兄弟リポ不要。ローカルは `npm run xcode:generate` 後に Run |

`swift build` / Xcode / GitHub Actions はいずれも **リモート SPM** のみで `S2JMaintenanceStore` を解決します。

---

## 更新後 `{@dependency_updates:s-h010}`

* `swift build` または `npm run lint:build` で確認 (ソース追加後)
* `package-lock.json` / `Package.resolved` (および Xcode 側) をコミット
* リリース時は `CHANGELOG.md` に追記

---

## 外部 CLUI (global-npm / global-Composer) `{@dependency_updates:s-clui-global-npm-global-composer}`

本リポジトリの **開発用 `package.json`** は docs-linter 等のみです。実行時依存はユーザー環境の `global-npm` / `global-composer` (`@s2j/global-npm`、Packagist 経由の `stein2nd/global-composer-setup` 等) であり、**Adapter が子プロセスで呼ぶ CLUI 契約** が実質的な「上流バージョン」です。

更新・検証のタイミング:

1. setup リポジトリで Issue がマージされ、npm / Composer で **グローバル CLI を再インストール**
2. 本リポジトリで Adapter が追随しているか確認 (npm **v2.4.0+** / Composer **v1.2.0+**、[#13](https://github.com/stein2nd/global-npm-setup/issues/13) / [#7](https://github.com/stein2nd/global-composer-setup/issues/7) 追随済み)
3. `swift test`、必要なら実機 GUI で list / check / upgrade / remove を確認

Issue 一覧 (2026-11-30起票済み) は [status.md §外部 CLUI 連携 Issue](status.md#external-clui-issues) を正本とします。要約:

### global-npm-setup `{@dependency_updates:s-global-npm-setup}`

| # | 内容 | Adapter 追随 (v2.4.0) |
| --- | --- | --- |
| [#9](https://github.com/stein2nd/global-npm-setup/issues/9) | `check --format json` | 済 |
| [#10](https://github.com/stein2nd/global-npm-setup/issues/10) | `list --format json` | 済 |
| [#11](https://github.com/stein2nd/global-npm-setup/issues/11) | 単体 `upgrade` | 済 |
| [#12](https://github.com/stein2nd/global-npm-setup/issues/12) | `remove` | 済 |
| [#13](https://github.com/stein2nd/global-npm-setup/issues/13) | 下流追跡 (本リポジトリ) | 済 — JSON Adapter + Cozy Brew 型 UI + History (2026-11-30) |

### `global-composer-setup` `{@dependency_updates:s-global-composer-setup}`

| # | 内容 | Adapter 追随 |
| --- | --- | --- |
| [#3](https://github.com/stein2nd/global-composer-setup/issues/3) | `check --format json` | 済 |
| [#4](https://github.com/stein2nd/global-composer-setup/issues/4) | `list --format json` | 済 |
| [#5](https://github.com/stein2nd/global-composer-setup/issues/5) | 単体 `upgrade` | 済 |
| [#6](https://github.com/stein2nd/global-composer-setup/issues/6) | `remove` | 済 |
| [#7](https://github.com/stein2nd/global-composer-setup/issues/7) | 下流追跡 (本リポジトリ) | 済 (2026-12-01) |

グローバル CLI の入れ直し例 (開発 Mac):

```zsh
npm install -g @s2j/global-npm@^2.4.0   # JSON ABI + upgrade/remove
# global-composer は install.md / Packagist 手順に従う (v1.2.0+ 推奨)
```

---

## 関連 `{@dependency_updates:s-h014}`

* [architecture.md §5](architecture.md) — 外部 SPM の位置付け
* [SPEC.md §7](SPEC.md) — CI
* [status.md §外部 CLUI 連携 Issue](status.md#external-clui-issues) — Issue 表の正本
* [S2J CozyBrew dependency_updates.md](https://github.com/stein2nd/s2j-cozy-brew/blob/main/docs/dependency_updates.md) — `swift:ncu` / `release:*` の正本
