# S2J CLI Manager — 用語・表記

[maintenance-store-npm-composer-decision.md](maintenance-store-npm-composer-decision.md) と CozyBrew [docs_mod/README.md](https://github.com/stein2nd/s2j-cozy-brew/blob/main/docs_mod/README.md) を補完します。

## 製品・リポジトリ `{@terms:s-h001}`

| 推奨表記 | 意味 |
| --- | --- |
| **S2J CLI Manager** | 製品名 (UI と README タイトル) |
| `s2j-cli-manager` | GitHub リポジトリ名 |
| **S2J CozyBrew** / **CozyBrew** | Homebrew GUI (短文は CozyBrew) |
| **S2J Maintenance Store** | 共有概念名 |
| `S2JMaintenanceStore` | Swift モジュール名 |

## ツール・バージョン表記 `{@terms:s-h002}`

**`ツール名 vバージョン番号`** (例: CozyBrew v1.1.0、Homebrew v7、Node.js v22.12)。

## UI、ナビゲーション `{@terms:s-ui}`

| 推奨 | 意味 |
| --- | --- |
| **ルート・ナビゲーション** | 上段のエコシステム択一 (TOP / Homebrew / npm / Composer) |
| **TOP** | 横断ダッシュボードタブ (旧「メイン画面」の集約行) |
| **ワークスペース・シェル** | `MainWorkspaceShell` / 固定手順 §4 ([workspace_shell_spec.md](workspace_shell_spec.md)) |
| **Catalog (npm)** | 公式 [npmjs.com](https://www.npmjs.com/) 参照 (brew Formulae カタログではない) |
| **Catalog (Composer)** | 公式 [Packagist](https://packagist.org/) 参照 |

## Global Package Setup シリーズ `{@terms:s-global-package-setup}`

| 推奨 | 非推奨 |
| --- | --- |
| [global-npm-setup](https://github.com/stein2nd/global-npm-setup) | `global-npm-Setup` 等 |
| `global-npm` (コマンド) | — |
| `@s2j/global-npm` (npm パッケージ) | — |
| [global-composer-setup](https://github.com/stein2nd/global-composer-setup) | `global-Composer-setup` |
| `global-composer` (コマンド) | — |
| `stein2nd/global-composer` (Packagist) | — |

## JSON / App Group `{@terms:s-json-app-group}`

| 推奨 | 備考 |
| --- | --- |
| App Group `group.com.s2j.maintenance` | — |
| JSON スライスキー `brew` / `npm` / `composer` | 常に小文字 |
| UI ラベル **Composer** | JSON キーは `composer` |
| `acknowledgments.npm` | UI は npm global |
| `acknowledgments.composer` | UI は Composer global |
| Bundle ID `com.s2j.CLIManager` | Merger ガード |
| `producer` `com.s2j.cliManager` | npm/Composer スライス (Merger 実装どおり) |

## 画面ラベル (brew / npm / Composer) `{@terms:s-brew-npm-composer}`

| UI | 含意 | 使わない場面 |
| --- | --- | --- |
| **Outdated** | 更新可能パッケージ (鮮度) | — |
| **Warnings** | `brew doctor` のみ | npm / Composer 行 |
| **Security** | `brew vulns` / `npm audit` / `composer audit` | doctor 件数の表示 |

## 状態・連携 `{@terms:s-h007}`

| 用語 | 意味 |
| --- | --- |
| **canonical** | `maintenance-snapshot.json` の `delta` / counts |
| **provisional** | CLI Manager の staleness 推定 (ラベル必須) |
| **acknowledged** | `user-state.json` の fingerprint 一致 (last access ではない) |
