# S2J CLI Manager — デザイン・ブランディング仕様

本ドキュメントでは、**S2J ファミリー** (CozyBrew, About Window, Source List) との一貫性と、CLI Manager 固有の識別を定義します。共通規約は [COMMON_SPEC.md](https://github.com/stein2nd/xcode-common-specs/blob/main/docs/COMMON_SPEC.md) が正本です。

---

## 1. ポジショニング `{@design_spec:s1}`

| 観点 | CozyBrew | CLI Manager |
| --- | --- | --- |
| メタファ | 温かい飲み物、「cozy」 | **ツールチェーン・横断管理** |
| 主色の印象 | Warm beige / Deep brown | 共通 SPEC の中立 UI 色を優先。アクセントでエコシステム色を **控えめ** に (npm: 赤系、Composer: 橙系はバッジのみ) |
| アイコン | カップ | **ハブ + ノード** (ダーク地) — `CLIManagerApp/Assets.xcassets/AppIcon.appiconset` |

---

## 2. 正式名称とアイコン `{@design_spec:s2}`

* **UI、メニュー:** **S2J CLI Manager** (`CFBundleDisplayName`、`Localizable.strings` の `app.navigation_title` / `app.menu.about`、About の `appName`)。
* `CLIManagerApp/Assets.xcassets` の `AppIcon.appiconset` で管理 (実装済み)。マスタは `CLIManagerApp/Resources/AppIcon-source.png` (1024×1024)。
* モチーフ: 中央ハブと周囲ノード (CLI 横断管理)。CozyBrew と **形状を混同しない** (同一カップモチーフの流用はしない)。
* About は [S2J About Window](https://github.com/stein2nd/s2j-about-window) `AboutView` + バンドル `AppIcon` (`NSApplication.shared.applicationIconImage`)。

---

## 3. タイポグラフィ `{@design_spec:s3}`

* UI: San Francisco (システムフォント)。
* 等幅: ログストリーム・パス表示に `monospaced` を使用 (CozyBrew の生ログ表示と同趣旨)。
* ワークスペース「ログ」: GroupBox + **コピー** ボタン ([ux_flows_spec.md §4.3](ux_flows_spec.md))。

---

## 3.1. ローカライズ `{@design_spec:s3-1}`

**対応言語:** 英語 (`en`) / 日本語 (`ja`)。開発言語・フォールバックは `en` (`Package.swift` `defaultLocalization`、`CFBundleDevelopmentRegion`)。

**リソース:** `Sources/CLIManagerUIComponents/Resources/{en,ja}.lproj/Localizable.strings`。アプリケーション UI 文言は `CLIManagerL10n` 経由 (Cozy Brew の `CozyBrewL10n` と同型)。

| 層 | 内容 |
| --- | --- |
| システム設定 | **一般 → 言語と地域 → 優先する言語** — `CLIManagerL10n` が `Locale.preferredLanguages` と framework `bundle.localizations` の交差で locale を決定 |
| アプリケーション宣言 | `project.yml` → `CLIManagerApp` `Info.plist`: `CFBundleLocalizations` (`en`,`ja`)、`CFBundleAllowMixedLocalizations: true` |
| About パネル本文 | `about.markdown` + `about.acknowledgementsGuidance` — `CLIManagerAbout.markdown` が `CLIManagerL10n` 経由で en/ja。謝辞シートはバンドル `ACKNOWLEDGEMENTS.md` をビルド生成のまま表示 (本文で案内) |
| ビルド形態 | SPM: `Bundle.module`。Xcode framework: `Bundle(for: BundleLocator.self)` |

**運用:** 正本は `en.lproj`。`npm run l10n:sync-ja` / `l10n:check-ja` (`scripts/sync-localizable-strings.py`)。

---

## 4. ラベル規約 (製品横断) `{@design_spec:s4}`

[TERMS.md](TERMS.md) と一致させます。

| 画面 | ラベル |
| --- | --- |
| brew 行 | Outdated / **Warnings** / Security |
| npm / Composer 行 | Outdated / **Security** のみ |
| provisional | staleness 推定時は文言で **provisional** を明示 |

---

## 5. S2J 共通コンポーネント `{@design_spec:s5}`

* **ルート・ナビゲーション:** エコシステム択一トグル (TOP / Homebrew / npm / Composer)。Homebrew は起動アクションのみ ([workspace_shell_spec.md §2](workspace_shell_spec.md))。
* **サイドバー:** `S2JSourceList` — CozyBrew フェーズ2と同様の `SourceItem.group` 階層 ([ux_flows_spec.md §4.1](ux_flows_spec.md))。
* **バッジ:** Security / Catalog は選択時 refresh。色は CozyBrew 踏襲。Catalog サイドバー件数はページ区分合計と一致。10,000件超は `SourceListCountBadgeFormat` でコンパクト表示 (`478K` 等)。
* **About:** `Window(id: about-cli-manager)` + メニュー項目名はローカライズキーで **S2J CLI Manager**。
* **操作オーバーレイ:** CozyBrew `BrewOperationOverlay` と同等の blocking ルールを Composer / npm の長時間 `install` に適用。
* **単一インスタンス:** プロセスは1つ (`LSMultipleInstancesProhibited` + `SingleInstanceLaunchGuard`)。メイン UI は `Window` 1枚のみ (About は別 `Window`)。[COMMON_SPEC.md §2–3](https://github.com/stein2nd/xcode-common-specs/blob/main/docs/COMMON_SPEC.md)。

---

## 6. ダークモード `{@design_spec:s6}`

* システム外観に準拠。ダッシュボードのエコシステム色は Light / Dark でコントラスト比を確保します。

---

## 7. アクセシビリティ `{@design_spec:s7}`

* CozyBrew と同水準: 一覧行、ツールバー Refresh、ダッシュボード行に `accessibilityLabel`。
* Security 件数は「件数 + 種別 (npm audit 等)」を VoiceOver で区別します。
