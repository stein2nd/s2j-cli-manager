# Apple Developer — App Group `group.com.s2j.maintenance`

CozyBrew (`com.s2j.CozyBrew`) と CLI Manager (`com.s2j.CLIManager`) が同じ Maintenance Store を共有するための手順です。Team ID は **PJWXCWS5U5** です。

## 1. Identifiers `{@apple-developer-app-group-setup:s1}`

[Apple Developer — Identifiers](https://developer.apple.com/account/resources/identifiers/list) で次を確認または作成します。

| 種別 | Identifier |
| --- | --- |
| App Groups | `group.com.s2j.maintenance` |
| App ID (macOS) | `com.s2j.CozyBrew` — Capability **App Groups** に上記をチェック |
| App ID (macOS) | `com.s2j.CLIManager` — 同上 |

App Group を先に作成し、各 App ID の Capabilities でその Group を有効にしてください。

## 2. リポジトリ側 (済みであること) `{@apple-developer-app-group-setup:s2}`

| リポジトリ | ファイル |
| --- | --- |
| s2j-cozy-brew | `CozyBrewApp/CozyBrewApp.entitlements` → `group.com.s2j.maintenance` |
| s2j-maintenance-store | App Group ID の仕様正本 (Entitlements は各アプリケーション) |
| s2j-cli-manager | `CLIManagerApp/CLIManagerApp.entitlements` → 同上 |
| 双方 | `project.yml` のアプリケーションターゲット: `CODE_SIGN_STYLE: Automatic`, `DEVELOPMENT_TEAM: PJWXCWS5U5`, `CODE_SIGN_ENTITLEMENTS` |

`npm run xcode:generate` は `project.yml` の `entitlements.properties` (App Group) を `*.entitlements` に同期します。正本は **project.yml の properties** です。

## 3. ビルドと検証 `{@apple-developer-app-group-setup:s3}`

```zsh
# 各リポジトリ
npm run xcode:generate
xcodebuild -project … -scheme … -configuration Debug -destination 'platform=macOS' build

# 署名に App Group が含まれるか
codesign -d --entitlements - /path/to/CLIManagerApp.app

# 期待: com.apple.security.application-groups → group.com.s2j.maintenance
```

初回起動後、macOS がコンテナを作成します。

`~/Library/Group Containers/group.com.s2j.maintenance/S2JMaintenance/maintenance-snapshot.json`

補助スクリプト: [`scripts/verify-maintenance-app-group.sh`](../scripts/verify-maintenance-app-group.sh)

## 4. フォールバックについて `{@apple-developer-app-group-setup:s4}`

Entitlements または Developer 登録が未整備のとき、Store は  
`~/Library/Application Support/com.s2j.CozyBrew/S2JMaintenance/` にフォールバックします。  
CLI Manager のワークスペースとダッシュボードに **App Group 未使用** の警告が出ます。

App Group 有効化後、必要ならフォールバック先の JSON を Group コンテナに手動コピーしてから両アプリケーションで Refresh してください。
