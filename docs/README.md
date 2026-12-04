# S2J CLI Manager — 実装メモ

**契約・仕様の正本は各 CLUI / CozyBrew リポジトリの `docs/`** です (本ディレクトリは製品側ドキュメント)。

## 読む順番 (実装前) `{@readme:s-h001}`

0. [status.md](status.md) — **実装状況・完了条件** (`{@status:s-features}` / `{@status:s100}`)
1. [specs.md](specs.md) — **仕様索引** · [SPEC.md](SPEC.md) — 包括仕様
2. [TERMS.md](TERMS.md) — 用語・表記
3. [workspace_shell_spec.md](workspace_shell_spec.md) — ルート・ナビゲーション、シェル、プロトコル指向 UI
4. [maintenance-store-npm-composer-decision.md](maintenance-store-npm-composer-decision.md) — Store / merge / UX 決定
5. [responsibility-boundaries.md](responsibility-boundaries.md) — SPEC 用の責務一文
6. [cli-manager-implementation-memo.md](cli-manager-implementation-memo.md) — 製品全体
7. Adapter: [global-npm-adapter-implementation-memo.md](global-npm-adapter-implementation-memo.md) / [global-composer-adapter-implementation-memo.md](global-composer-adapter-implementation-memo.md)
8. [cozybrew-issues-21-22-implementation-memo.md](cozybrew-issues-21-22-implementation-memo.md) — CozyBrew v1.1.0連携

## 本リポジトリ (CLI Manager) `{@readme:s-cli-manager}`

| ドキュメント | 内容 |
| --- | --- |
| [status.md](status.md) | 機能一覧・100% チェックリスト |
| [workspace_shell_spec.md](workspace_shell_spec.md) | ルート・ナビゲーション、シェル手順、Pane 契約 |
| [cli-manager-implementation-memo.md](cli-manager-implementation-memo.md) | 製品位置付け、アーキテクチャー、ダッシュボード、**P0– P5** |
| [global-npm-adapter-implementation-memo.md](global-npm-adapter-implementation-memo.md) | `global-npm` Adapter、audit、`slices.npm` |
| [global-composer-adapter-implementation-memo.md](global-composer-adapter-implementation-memo.md) | `global-composer` Adapter、`composer audit`、`slices.composer` |
| [cozybrew-issues-21-22-implementation-memo.md](cozybrew-issues-21-22-implementation-memo.md) | CozyBrew 連携 (`#21` / `#22`) |

## 外部正本 `{@readme:s-h003}`

| トピック | リポジトリ / パス |
| --- | --- |
| Global npm CLUI | [global-npm-setup/docs/](https://github.com/stein2nd/global-npm-setup/tree/main/docs) |
| Global Composer CLUI | [global-composer-setup/docs/](https://github.com/stein2nd/global-composer-setup/tree/main/docs) |
| Homebrew GUI + Maintenance Store | [maintenance-sharing-spec.md](https://github.com/stein2nd/s2j-cozy-brew/blob/main/docs/maintenance-sharing-spec.md)、[brew-vulns-spec.md](https://github.com/stein2nd/s2j-cozy-brew/blob/main/docs/brew-vulns-spec.md) |

**参照リリース:** CozyBrew v1.1.0 (2026-11-29)
