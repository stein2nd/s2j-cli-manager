import S2JAboutWindow
import SwiftUI

public struct CLIManagerAboutView: View {
    public let appName: String
    public let markdown: String
    public let licenseResourceName: String
    public let acknowledgementsResourceName: String
    public let primaryLinkTitle: String
    public let primaryLinkURL: URL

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
