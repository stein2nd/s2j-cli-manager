# S2J CLI Manager — デザイン・ブランディング仕様

本ドキュメントでは、**S2J ファミリー** (CozyBrew, About Window, Source List) との一貫性と、CLI Manager 固有の識別を定義します。共通規約は [COMMON_SPEC.md](https://github.com/stein2nd/xcode-common-specs/blob/main/docs/COMMON_SPEC.md) が正本です。

---

## 1. ポジショニング `{@design_spec:s1}`

| 観点 | CozyBrew | CLI Manager |
| --- | --- | --- |
| メタファ | 温かい飲み物、「cozy」 | **ツールチェーン・横断管理** |
| 主色の印象 | Warm beige / Deep brown | 共通 SPEC の中立 UI 色を優先。アクセントでエコシステム色を **控えめ** に (npm: 赤系、Composer: 橙系はバッジのみ) |
| アイコン | カップ | **未確定** — About と Dock で一貫するセットを P0で定義 |

---

## 2. アプリケーションアイコン `{@design_spec:s2}`

* 1024×1024px ソースを `CLIManagerApp/Assets.xcassets` に配置 (P0)。
* CozyBrew と **形状を混同しない** (同一カップモチーフの流用はしない)。
* About は [S2J About Window](https://github.com/stein2nd/s2j-about-window) `AboutView` + バンドル `AppIcon`。

---

## 3. タイポグラフィ `{@design_spec:s3}`

* UI: San Francisco (システムフォント)。
* 等幅: ログストリーム・パス表示に `monospaced` を使用 (CozyBrew の生ログ表示と同趣旨)。
* ワークスペース「ログ」: GroupBox + **コピー** ボタン ([ux_flows_spec.md §4.3](ux_flows_spec.md))。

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

* **サイドバー:** `S2JSourceList` — CozyBrew フェーズ2と同様の `SourceItem.group` 階層を推奨 ([ux_flows_spec.md §2](ux_flows_spec.md))。
* **About:** `Window(id: about-cli-manager)` + メニュー項目名はローカライズキーで **S2J CLI Manager**。
* **操作オーバーレイ:** CozyBrew `BrewOperationOverlay` と同等の blocking ルールを Composer / npm の長時間 `install` に適用。

---

## 6. ダークモード `{@design_spec:s6}`

* システム外観に準拠。ダッシュボードのエコシステム色は Light / Dark でコントラスト比を確保します。

---

## 7. アクセシビリティ `{@design_spec:s7}`

* CozyBrew と同水準: 一覧行、ツールバー Refresh、ダッシュボード行に `accessibilityLabel`。
* Security 件数は「件数 + 種別 (npm audit 等)」を VoiceOver で区別します。
