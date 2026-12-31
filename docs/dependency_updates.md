# S2J CLI Manager — 依存モジュールの更新

本リポジトリでは、用途の異なる2系統の依存を管理します。

| 種別 | 定義ファイル | ロックファイル | 取得先 (npm の `node_modules` 相当) |
| --- | --- | --- | --- |
| ドキュメント lint (npm) | `package.json` | `package-lock.json` | `node_modules/` |
| Swift ライブラリ (SPM) | `Package.swift` | `Package.resolved` | `.build/` (通常は Git 管理外) |

Xcode プロジェクト利用時は、ルートの `Package.resolved` に加え、Xcode ワークスペース内の `swiftpm/Package.resolved` もそろえます。

* パス: `{project.yml の name}.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved` (本リポは `s2j-cli-manager.xcodeproj/...`)
* `npm run swift:install` / `swift:ncu:update` が [`scripts/swift-deps.sh`](../scripts/swift-deps.sh) で自動同期 (`xcodegen` 未実行時はスキップ)
* `swift package` は **`xcrun swift`** (`TOOLCHAINS` 未設定)。`.build` 使用中は reset を事前スキップ。reset 失敗時も update 続行 (`SWIFT_DEPS_VERBOSE=1` で swift stderr 表示)。`SWIFT_DEPS_SKIP_RESET=1` で常に reset 省略 ([Cozy Brew dependency_updates](https://github.com/stein2nd/s2j-cozy-brew/blob/main/docs/dependency_updates.md) と同一 `swift-deps.sh`)
* `check` / `install` と依存なしリポ: 正本は [Cozy Brew dependency_updates § `check` / `install`](https://github.com/stein2nd/s2j-cozy-brew/blob/main/docs/dependency_updates.md)([s2j-maintenance-store](https://github.com/stein2nd/s2j-maintenance-store) など。本アプリは `.package` あり)

---

## CLI Manager の開発用 npm スクリプト (抜粋) `{@dependency_updates:s-cli-manager-npm}`

| スクリプト | 用途 |
| --- | --- |
| `npm run lint:docs` | `@s2j/docs-linter` — `docs/**/*.md` 等 |
| `npm run docs:heading-tags` | `scripts/apply-heading-tags.py` |
| `npm run xcode:generate` | `project.yml` から `s2j-cli-manager.xcodeproj` を再生成 |
| `npm run lint:swift` | `xcode:generate` → … → **`lint:build-index-for-periphery`** → `lint:periphery` |
| `npm run lint:build-index-for-periphery` | [`scripts/build-index-for-periphery.sh`](../scripts/build-index-for-periphery.sh) — Index Store 付き `xcodebuild` (`.periphery.yml` の Scheme。Cozy Brew 同一) |
| `npm run lint:periphery` | [`scripts/lint-periphery.sh`](../scripts/lint-periphery.sh) — `periphery scan --strict` (Xcode toolchain 固定) |
| `npm run lint:build` | `xcodebuild build` (`CLIManagerApp`、署名なしビルド) |
| `npm run version:sync` | `package.json` の `version` / `buildNumber` → `project.yml`、`Info.plist` → `xcodegen`。併せて、**`package-lock.json` のルートバージョン** を追随 ([`sync-package-lock-version.mjs`](../scripts/sync-package-lock-version.mjs)) |
| `npm run version:check` | 上記と **lock ルートバージョン** が同期済みか確認 (CI: `swift-quality.yml`) |
| `npm run version:bump-build` | `buildNumber` を +1してから `version:sync` 相当 |
| `npm run ack:doctor` / `ack:generate` | `@s2j/acknowledgements` |
| `npm run ack:trace-sbom` / `ack:trace-sbom:partials` | `scripts/trace-ack-sbom.mjs` — SBOM の License 分布、1件追跡 (`ack:generate:intermediate` 後) |
| `npm run ack:syft-ab-checkouts` | `partial-1` の Syft バージョン A/B (`scripts/syft-ab-checkouts.mjs`) |
| `npm run ack:syft-extraargs-experiments` | `syft.extraArgs` 手動実験 (`scripts/run-syft-extraargs-experiments.mjs`) |
| `npm run ack:compare-syft-variants` | 上流 vs fork Syft の Notice / SBOM 比較 (`scripts/compare-ack-syft-variants.mjs`) |
| `npm run release:after-spm-update` | [`release-milestones.sh`](../scripts/release-milestones.sh) — `swift:ncu` → `xcode:generate` → `lint:build` → `refresh-committed-xcodeproj` |
| `npm run release:before-release-build` | 同上 — `version:check` → `swift:ncu` |
| `npm run release:after-release-build` | 同上 — `ack:doctor` → `ack:generate` → `release:check-commit-paths` |
| `npm run release:build-distribution` | 同上 — `build:release` → Ack → `release:check-commit-paths` |
| `npm run release:refresh-xcodeproj` / `release:check-commit-paths` | Cozy Brew 同型 — Git 追跡の `.xcodeproj` / Ack / `Package.resolved` 等 ([`scripts/release-commit-lib.sh`](../scripts/release-commit-lib.sh)) |
| `npm run release:before-tag-push` | `git tag` / GitHub Release の直前 (`check-release-working-tree.sh --require-clean`) |
| `npm run release:package-zip` | `build/DerivedData` の Release `.app` を `S2J-CLI-Manager-<version>-macOS.zip` に zip 化 |
| `npm run release:upload-github-asset` | 上記 zip を **同バージョン** の GitHub Release に添付 (`gh release upload`) |
| `npm run build:release` | Release を `build/DerivedData` にビルドのみ |
| `npm run swift:ncu` / `swift:install` | SPM pin 確認、`Package.resolved` 更新 ([scripts/swift-deps.sh](../scripts/swift-deps.sh)) |
| `npm run swift:pin-diff` | [scripts/spm-pin-diff.sh](../scripts/spm-pin-diff.sh) — コミット済み `Package.resolved` の identity 差分 |
| `npm run ack:init` | `s2j-acknowledgements init --preset macos-app` (`onot.yaml` / `ack.config.json` テンプレート) |

---

## バージョン番号の正本 (CLIManagerApp) `{@dependency_updates:s-climanagerapp}`

| 項目 | 正本 | 備考 |
| --- | --- | --- |
| 表示バージョン (`MARKETING_VERSION`) | `package.json` → `version` | SemVer |
| ビルド (`CURRENT_PROJECT_VERSION`) | `package.json` → `buildNumber` | 配布物を出すたびに更新 |
| Run Number | **使わない** | CozyBrew と同じ方針 |

`npm run version:sync` は [scripts/sync-app-version.mjs](../scripts/sync-app-version.mjs) が実行します。**SPM (Maintenance Store):** [Package.swift](../Package.swift) / [project.yml](../project.yml) で `s2j-maintenance-store` を **`branch: main` 追従** (CozyBrew と同様)。ロックは [Package.resolved](../Package.resolved)。

**リリースチェックリスト (配布用)**

1. 依存: npm は `ncu` / `ncu -u` → `npm install`。SPM は `swift:ncu` → `swift:ncu:update` → `swift:install` → **`npm run release:after-spm-update`**
2. バージョン: `package.json` の `version` / `buildNumber` を更新 (`version:bump-build` 可)
3. 同期: `npm run version:sync`
4. 品質: `npm run lint:docs`、`npm run lint:swift`
5. 配布ビルド: **`npm run release:before-release-build`** のあと **`npm run release:build-distribution`** (または `build:release` → **`npm run release:after-release-build`**)。`build:release*` は完了後に **`refresh-committed-xcodeproj`** (`release-commit-lib` 経由)
6. **`npm run release:check-commit-paths`** の案内どおり `.xcodeproj` / `ACKNOWLEDGEMENTS.md` / `Package.resolved` 等をコミット → Run でスモーク
7. 公開前: CHANGELOG 追記 → **`npm run release:before-tag-push`** (`--require-clean`) → `git push` → `git tag v*` → `git push origin v*` → **`gh release create v*`**
8. **`npm run release:upload-github-asset`** — 手順5の Release `.app` を zip し、同じタグの GitHub Release に添付 (notarize は別途)

`npm run ack:generate` は Syft が Release `.app` の `CFBundleShortVersionString` を SBOM に載せるため、生成のあと **`scripts/sync-ack-host-from-package.mjs`** で Components 表のホスト行 Version を `package.json` の `version` に上書きします (`pipeline.noticeProductNameRef` が行名の正本)。**`npm run build:release*`** は `-derivedDataPath build/DerivedData` のため、[ack.config.json](../ack.config.json) で **`xcode.appPath`** を `CLIManagerApp.app` に固定し、**fork Syft** (`tools.syftPath` / `syft.extraArgs`) を CozyBrew [dependency_updates §Ack](https://github.com/stein2nd/s2j-cozy-brew/blob/main/docs/dependency_updates.md) と同様に指定します。**`pipeline.noticeLocale`** (本リポは **`ja`**) は onot 生成の Notice 言語です。About パネル本文のローカライズ (`CLIManagerL10n` の `about.*`) とは別です。開発依存は **`@s2j/acknowledgements` ^0.6.0**、**`@s2j/oss-notice` ^0.1.1** 以上を想定 (`appPath` から `SourcePackages/checkouts` を解決)。`ack:generate` 後は **Release 再ビルド** してバンドル内 Resources を更新してから About / 謝辞シートを確認してください。依存の `(unknown)` License を SPDX 上で追うときは **`npm run ack:generate:intermediate`** のあと [Cozy Brew ack-sbom-license-trace.md](https://github.com/stein2nd/s2j-cozy-brew/blob/main/docs/ack-sbom-license-trace.md) / **`npm run ack:trace-sbom`**、Syft バージョン、cataloger 検証は **`ack:syft-ab-checkouts`**・**`ack:syft-extraargs-experiments`**、上流比較は **`ack:compare-syft-variants`** — `--write-upstream-config` で overlay JSON。

---

## 署名 (Team / Configuration) `{@dependency_updates:s-team-configuration}`

[CozyBrew dependency_updates.md §署名](https://github.com/stein2nd/s2j-cozy-brew/blob/main/docs/dependency_updates.md) と同型を推奨します。

* **正本:** `project.yml` の `DEVELOPMENT_TEAM`、`CODE_SIGN_STYLE: Automatic`
* **App Group:** `group.com.s2j.maintenance` を CLI Manager Entitlements に付与 (CozyBrew と同一 Team)。手順は [apple-developer-app-group-setup.md](apple-developer-app-group-setup.md)
* **Framework:** 埋め込み SPM ターゲットは `CODE_SIGNING_ALLOWED: NO`、署名は App の Embed で行う
* **`npm run xcode:generate` のあと:** Xcode を閉じてから再生成するか、プロジェクトを開き直してください。
* **「Update to recommended settings」:** Perform Changes の前に `project.yml` と重複しないか確認し、正本は `npm run xcode:generate` を推奨。[CozyBrew dependency_updates §署名](https://github.com/stein2nd/s2j-cozy-brew/blob/main/docs/dependency_updates.md) と同型。特に **`CLIManagerApp` の Enable Register App Groups** は `REGISTER_APP_GROUPS: YES` を `project.yml` に記載 (`lint:maintenance-app-group` が検証)。
* **Project > Info > Configurations が Debug に戻る:** `options.defaultConfig: Release` を指定しないと `xcodegen` 後は Debug が command-line デフォルトになります。Xcode で手変更せず `project.yml` → `npm run xcode:generate` してください。

---

## Periphery (ローカル vs CI) `{@dependency_updates:s-periphery-vs-ci}`

| 環境 | 推奨 |
| --- | --- |
| **ローカル Mac** | `brew install periphery` (または PATH 上の v3.x)。**`lint:swift`** が先に **`lint:build-index-for-periphery`** で Index を生成し、**`lint:periphery`** は **`lint-periphery.sh`** のみ (swiftly の PATH 衝突回避) |
| **GitHub Actions** | [.github/workflows/swift-quality.yml](../.github/workflows/swift-quality.yml) が正本 (Release zip + `DYLD_LIBRARY_PATH`) |

**Swift / シェル:** コンパイラの正本は **Xcode** (`xcode-select` / `xcrun`)。SPM は `scripts/swift-deps.sh` が `env -u TOOLCHAINS xcrun swift` を使います。ローカルでは **ログインシェル (Cursor の `zsh -l` 含む) と対話シェルで同じ `which swift` になるよう** `.zprofile` から `.zshrc` を読み、Xcode toolchain を PATH 先頭にします。`~/.swiftly/env.sh` で swiftly を PATH 先頭にしていると、リポの `.swift-version` (`6.0`) と未インストール toolchain で **`swift -version` が失敗し Periphery が abort (終了 `133`)** することがあります。swift.org 向けは `cd ~ && swiftly use …` でグローバルデフォルトを変え、**リポ内で `swiftly use` すると `.swift-version` を書き換える** ので注意してください。

Cozy Brew と同様、CI では Homebrew formula の Periphery は非推奨注釈のため Release 直置きを使用します。

CLI Manager の [`.periphery.yml`](../.periphery.yml) では `exclude_targets: [S2JMaintenanceStore]` を指定します。CLI Manager は **brew 専用 merge API** を参照しないため偽陽性となるためです。Store 本体の dead code 検査は **[s2j-maintenance-store](https://github.com/stein2nd/s2j-maintenance-store)** 側の `lint:periphery` が正本です。

**リリース用補助スクリプト** ([S2J Cozy Brew dependency_updates §リリース用補助](https://github.com/stein2nd/s2j-cozy-brew/blob/main/docs/dependency_updates.md#リリース用補助スクリプト-xcodeproj--追跡パス)): [`release-commit-lib.sh`](../scripts/release-commit-lib.sh)、[`refresh-committed-xcodeproj.sh`](../scripts/refresh-committed-xcodeproj.sh)、[`check-release-working-tree.sh`](../scripts/check-release-working-tree.sh) は Cozy Brew と **同一内容** で維持します。

### `release-milestones.sh` と配布ビルド `{@dependency_updates:s-release-milestones-sh}`

[`release-milestones.sh`](../scripts/release-milestones.sh) が `release:*` npm スクリプトの実体です。`ack.config.json` がない SPM ライブラリ向けリポでは Ack ステップを自動スキップします (本アプリは Ack あり)。

| マイルストーン | 主な処理 |
| --- | --- |
| `after-spm-update` | `swift:ncu` → `xcode:generate` → `lint:build` → `refresh-committed-xcodeproj` |
| `before-release-build` | `version:check` → `swift:ncu` |
| `after-release-build` | `ack:doctor` → `ack:generate` → `check-release-working-tree --suggest` |
| `build-distribution` | `build:release` → Ack → `--suggest` |
| `before-tag-push` | `version:check` → `swift:ncu` → `lint:docs` → `check-release-working-tree --require-clean` |
| `upload-github-release` | `package-release-zip` → `gh release upload` (macOS アプリ配布リポ専用) |

[`scripts/install-applications.sh`](../scripts/install-applications.sh) の `build:release*` は Release ビルドの **前に `xcode:generate`**、**後に `refresh-committed-xcodeproj`** を実行します (DerivedData 更新と Git 追跡 `.xcodeproj` の整合)。

[`release-commit-lib.sh`](../scripts/release-commit-lib.sh) が `check-release-working-tree` 向けに監視する追跡パスの例: `${project}.xcodeproj/` (workspace / `xcshareddata` 含む)、`project.yml`、`package.json`、`Package.resolved`、`CHANGELOG.md`、`ack.config.json` の `output` (本リポは `CLIManagerApp/Resources/ACKNOWLEDGEMENTS.md`)。

### Ack SBOM 追跡 (開発用) `{@dependency_updates:s-ack-sbom}`

`(unknown)` License や Syft cataloger の切り分け用です。正本フローは [Cozy Brew ack-sbom-license-trace.md](https://github.com/stein2nd/s2j-cozy-brew/blob/main/docs/ack-sbom-license-trace.md) です。

| npm | 用途 |
| --- | --- |
| `ack:generate:intermediate` | 中間 SBOM / partial を `build/oss-notice/` に保持 |
| `ack:trace-sbom` / `ack:trace-sbom:partials` | [`trace-ack-sbom.mjs`](../scripts/trace-ack-sbom.mjs) — License 分布、1件追跡 |
| `ack:syft-ab-checkouts` | checkout スキャン Syft の A/B |
| `ack:syft-extraargs-experiments` | `syft.extraArgs` の手動実験 |
| `ack:compare-syft-variants` | fork Syft と上流 Syft の Notice / SBOM 比較 |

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

## SPM (手動) `{@dependency_updates:s-spm}`

[Package.swift](../Package.swift) / [project.yml](../project.yml) で定義する S2J 依存:

| パッケージ | 用途 | pin の考え方 |
| --- | --- | --- |
| `S2JMaintenanceStore` | Maintenance JSON、Merger SPI | **[s2j-maintenance-store](https://github.com/stein2nd/s2j-maintenance-store) `branch: main`** (CozyBrew と同一 revision を `Package.resolved` でそろえる) |
| `s2j-source-list` | サイドバー | CozyBrew 同様 **`main` 追従** または `from:` — **v2.0.14以降** 推奨 |
| `s2j-about-window` | About | CozyBrew 同様 **`main` 追従** または semver pin |

### 推奨フロー `{@dependency_updates:s-h009}`

```zsh
npm run swift:ncu              # pin 差分の確認
npm run swift:ncu:update       # 更新候補の適用 (任意)
npm run swift:install          # resolve + Xcode 側 Package.resolved 同期
npm run release:after-spm-update   # 更新後の xcodegen + lint:build
```

`Package.resolved` をコミットし、Xcode workspace の `swiftpm/Package.resolved` も [scripts/swift-deps.sh](../scripts/swift-deps.sh) (`swift:install`) で同期します。

### `scripts/swift-deps.sh` `{@dependency_updates:s-scripts-swift-deps-sh}`

[S2J Cozy Brew dependency_updates.md](https://github.com/stein2nd/s2j-cozy-brew/blob/main/docs/dependency_updates.md) と **同一内容** の S2J 共通スクリプトです (About Window / Maintenance Store 横展開を含む)。本アプリは `Package.swift` に **3つの `branch: main` 依存** があります。

| npm | サブコマンド | 役割 (npm 相当) |
| --- | --- | --- |
| `swift:ncu` | `check` | 更新があるか確認 (`ncu`) |
| `swift:ncu:update` | `update` | `from:` を最新 tag に上げてから入れ直し (`ncu -u` + `install`) |
| `swift:install` | `install` | クリーンに解決・取得 (`npm install`) |

**`check`**

* `Package.swift` に **リモート `.package` がない:** 成功終了 (`Package.resolved` 不要。Store 単体リポなど)。
* 依存があるのに `Package.resolved` がない: 失敗し、`swift:install` を案内。
* `branch: "main"`: `git ls-remote` の `main` revision と pin を比較。**`latest tag:` 行を常に表示** (`✓` / `↑` どちらでも。`v2.0.31` / `2.0.31` 両対応)。GitHub Releases Latest とそろえるには **同名 Git tag** (`gh release create v*`)。`--title` のみでは `check` に反映されない。表示例: [Cozy Brew dependency_updates §swift:ncu 表示例](https://github.com/stein2nd/s2j-cozy-brew/blob/main/docs/dependency_updates.md#swiftncu-の表示例-branch-main)
* `from: "x.y.z"`: リモートの最新 SemVer tag と下限を比較。
* **pin が古い:** 終了コード **1** (`release:before-tag-push` / `release:before-release-build` のゲート)。

**`update`**

* `from:` 指定のみ `Package.swift` を書き換え。
* **`branch:` は manifest を変えず** `install` で `Package.resolved` だけ更新。

**`install`**

* `swift_pkg package reset` → ルート `Package.resolved` 削除 → `swift package update` → 冒頭の Xcode 側 `swiftpm/Package.resolved` にコピー (`project.yml` の `name` から `.xcodeproj` を解決。未生成時はメッセージのみでスキップ)。
* **Swift 実行:** `xcode-select` がある環境では `env -u TOOLCHAINS xcrun swift` — Xcode SDK と manifest コンパイルの整合。
* **reset の扱い:** `.build` が他プロセス使用中なら reset をスキップして update 続行。reset 失敗時も `Package.resolved` 削除 + update で続行 (完全クリーンではない旨を表示)。

| 環境変数 | 意味 |
| --- | --- |
| `SWIFT_DEPS_SKIP_RESET=1` | `install` / `update` で常に `swift package reset` を省略 |
| `SWIFT_DEPS_VERBOSE=1` | reset 失敗時に `swift` の stderr も表示 |

補助: [scripts/spm-pin-diff.sh](../scripts/spm-pin-diff.sh) — コミット前に **どの identity の revision が変わったか** を表示 (`swift:ncu` の「更新あり」と併用)。

### `S2JMaintenanceStore` (`main` 追従) `{@dependency_updates:s-s2jmaintenancestore-main}`

* `s2j-source-list` / `s2j-about-window` と同様 **`main` 追従**。実 revision は [Package.resolved](../Package.resolved) を正とし、[S2J CozyBrew](https://github.com/stein2nd/s2j-cozy-brew) と friend 契約がずれないよう同時に更新することを推奨します。
* Store API 変更時は [cozybrew-issues-21-22-implementation-memo.md](cozybrew-issues-21-22-implementation-memo.md) と [s2j-maintenance-store CHANGELOG](https://github.com/stein2nd/s2j-maintenance-store/blob/main/CHANGELOG.md) (タグ例: **`v0.0.5`**) を確認し、`swift package update s2j-maintenance-store` で `Package.resolved` を更新してからビルド・スモークします。消費側 pin 方針は [s2j-maintenance-store `SPEC_CICD.md` §7](https://github.com/stein2nd/s2j-maintenance-store/blob/main/docs/SPEC_CICD.md)、Store 側タグ手順は同 §6を参照してください。

### Xcode と `Package.swift` の二重管理 `{@dependency_updates:s-xcode-package-swift}`

CozyBrew [dependency_updates §Xcode と Package.swift](https://github.com/stein2nd/s2j-cozy-brew/blob/main/docs/dependency_updates.md) と同じ注意:

| 経路 | 定義 | 備考 |
| --- | --- | --- |
| **CLI / `swift build`** | ルート `Package.swift` (`s2j-maintenance-store` 含む **`branch: main`**) | ロック: `Package.resolved` |
| **Xcode / Run** | `project.yml` の `packages:` — 全 S2J 依存は `Package.swift` と同一 | CI (`lint:swift`) で兄弟リポ不要。ローカルは `npm run xcode:generate` 後に Run |

`swift build` / Xcode / GitHub Actions はいずれも **リモート SPM** のみで `S2JMaintenanceStore` を解決します。

---

## 更新後 `{@dependency_updates:s-h013}`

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

## 関連 `{@dependency_updates:s-h017}`

* [architecture.md §5](architecture.md) — 外部 SPM の位置付け
* [SPEC.md §7](SPEC.md) — CI
* [status.md §外部 CLUI 連携 Issue](status.md#external-clui-issues) — Issue 表の正本
* [S2J CozyBrew dependency_updates.md](https://github.com/stein2nd/s2j-cozy-brew/blob/main/docs/dependency_updates.md) — [`scripts/swift-deps.sh`](../scripts/swift-deps.sh) (`check` / `install` 含む) / `release:*` の正本
