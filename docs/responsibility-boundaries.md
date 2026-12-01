# S2J CLI Manager — 責務境界 — SPEC 用の一文

[SPEC.md §0](SPEC.md) に収録済み。本ファイルは単体引用用の正本です。

| # | 1行 (SPEC 文) |
| --- | --- |
| R1 | Homebrew の `brew` 実行、Upgrade の正本は **S2J CozyBrew** とし、S2J CLI Manager は `slices.brew` を **読取専用** で表示する。 |
| R2 | グローバル npm / Composer の鮮度・更新の正本は **`global-npm` / `global-composer` CLUI** とし、CLI Manager は **再実装せず** 子プロセスで呼ぶ。 |
| R3 | `npm audit` / `composer audit` の canonical 結果は CLI Manager が取得し **`slices.npm` / `slices.composer` にのみ** 書く。`brew vulns` は CozyBrew のみ。 |
| R4 | ダッシュボードの脆弱性、Outdated 件数は **エコシステム別行** とし、**合算バッジにしない**。 |
| R5 | `maintenance-snapshot.json` の merge 権限は **スライス単位** (brew = CozyBrew、npm / Composer = CLI Manager)。Bundle ID ガードに従う。 |
| R6 | staleness プローブは **CLI Manager 専用** とし、表示は **provisional** ラベルで canonical と区別する。 |
| R7 | 「新規発生」のユーザー基準は **`user-state.json` の acknowledged + fingerprint** とし、起動時刻 (last access) は使わない。 |
