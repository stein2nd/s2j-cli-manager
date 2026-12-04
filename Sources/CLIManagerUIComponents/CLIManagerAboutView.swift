import S2JAboutWindow
import SwiftUI

/// S2J About ウィンドウ用のラッパービュー。
public struct CLIManagerAboutView: View {
    /// アプリ表示名。
    public let appName: String
    /// About 本文 (Markdown)。
    public let markdown: String
    /// バンドル内ライセンスリソース名。
    public let licenseResourceName: String
    /// バンドル内謝辞リソース名。
    public let acknowledgementsResourceName: String
    /// ヘッダーに表示する主リンクのタイトル。
    public let primaryLinkTitle: String
    /// ヘッダーに表示する主リンクの URL。
    public let primaryLinkURL: URL

    /// About 画面の表示内容を指定して初期化する。
    public init(
        appName: String = "S2J CLI Manager",
        markdown: String,
        licenseResourceName: String,
        acknowledgementsResourceName: String,
        primaryLinkTitle: String,
        primaryLinkURL: URL
    ) {
        self.appName = appName
        self.markdown = markdown
        self.licenseResourceName = licenseResourceName
        self.acknowledgementsResourceName = acknowledgementsResourceName
        self.primaryLinkTitle = primaryLinkTitle
        self.primaryLinkURL = primaryLinkURL
    }

    /// About ウィンドウの UI を構成する。
    public var body: some View {
        AboutView(
            content: markdown,
            appName: appName,
            headerOptions: AboutHeaderOptions(
                style: .classicHorizontal,
                showBuildNumber: true,
                primaryLinkTitle: primaryLinkTitle,
                primaryLinkURL: primaryLinkURL
            ),
            licenseResourceName: licenseResourceName,
            acknowledgementsResourceName: acknowledgementsResourceName,
            resourceBundle: .main
        )
        .frame(minWidth: 480, minHeight: 480)
    }
}
