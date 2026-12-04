# S2J CLI Manager — 仕様書の起点

本ドキュメントでは、Swift アプリケーション **S2J CLI Manager** の仕様を細分化した各ファイルへのリンクを提供します。

* 本アプリケーションの設計は、下記の共通 SPEC に準拠します。
    * [Swift / SwiftUI 共通仕様](https://github.com/stein2nd/xcode-common-specs/blob/main/docs/COMMON_SPEC.md)
* 下記は、本アプリケーション固有の仕様です。
* **CLUI 契約** (`global-npm` / `global-composer`) の正本は各 setup リポジトリの `docs/` です。本リポジトリは **GUI と Maintenance Store 書込** の正本とします。

---

## 仕様書一覧 `{@specs:s-h001}`

| ファイル | 役割 |
| --- | --- |
| [overview.md](overview.md) | 存在理由、要件ゴール、CozyBrew との役割分担 |
| [architecture.md](architecture.md) | モジュール分割、Adapter / Coordinator 責務 |
| [models_spec.md](models_spec.md) | パッケージ行、メンテナンス・スナップショット、audit DTO |
| [workspace_shell_spec.md](workspace_shell_spec.md) | ルート・ナビゲーション、シェル手順、プロトコル指向 UI 契約 |
| [ux_flows_spec.md](ux_flows_spec.md) | ダッシュボード、ワークスペース、CozyBrew から逆輸入する汎用 UX |
| [design_spec.md](design_spec.md) | デザイン、S2J ファミリーとの一貫性 |
| [status.md](status.md) | **実装状況の入口** (`{@status:s-features}` / `{@status:s100}`) |
| [SPEC.md](SPEC.md) | **包括仕様** (責務 §0、Backlog、本リポジトリ正本) |
| [dependency_updates.md](dependency_updates.md) | npm / SPM 依存の確認・更新・バージョン同期 |

### 設計メモ (詳細、ADR) `{@specs:s-adr}`

| ファイル | 役割 |
| --- | --- |
| [TERMS.md](TERMS.md) | 用語・表記 |
| [maintenance-store-npm-composer-decision.md](maintenance-store-npm-composer-decision.md) | Store merge、UX 決定 |
| [responsibility-boundaries.md](responsibility-boundaries.md) | 責務一文 (SPEC 昇格候補) |
| [cli-manager-implementation-memo.md](cli-manager-implementation-memo.md) | 製品全体、P0– P5 |
| [global-npm-adapter-implementation-memo.md](global-npm-adapter-implementation-memo.md) | npm Adapter 実装ノート |
| [global-composer-adapter-implementation-memo.md](global-composer-adapter-implementation-memo.md) | Composer Adapter 実装ノート |
| [cozybrew-issues-21-22-implementation-memo.md](cozybrew-issues-21-22-implementation-memo.md) | CozyBrew Store 連携 |

### 外部正本 `{@specs:s-h003}`

| トピック | 正本 |
| --- | --- |
| Maintenance Store | [s2j-maintenance-store maintenance-sharing-spec.md](https://github.com/stein2nd/s2j-maintenance-store/blob/main/docs/maintenance-sharing-spec.md) |
| `brew vulns` | [brew-vulns-spec.md](https://github.com/stein2nd/s2j-cozy-brew/blob/main/docs/brew-vulns-spec.md) |
| global-npm CLUI | [global-npm-setup/docs/](https://github.com/stein2nd/global-npm-setup/tree/main/docs) |
| global-Composer CLUI | [global-composer-setup/docs/](https://github.com/stein2nd/global-composer-setup/tree/main/docs) |

---

## 読み方 `{@specs:s-h004}`

1. [overview.md](overview.md) — 何を作るか / 何を作らないか
2. [architecture.md](architecture.md) + [models_spec.md](models_spec.md) — **各 Adapter が備えるべきもの**
3. [workspace_shell_spec.md](workspace_shell_spec.md) — **ルート・ナビゲーション、シェル、プロトコル契約**
4. [ux_flows_spec.md](ux_flows_spec.md) — **画面フローと逆輸入部品**
5. [SPEC.md](SPEC.md) — 包括版、Backlog
6. 実装フェーズは [cli-manager-implementation-memo.md §7](cli-manager-implementation-memo.md) と [status.md](status.md)
