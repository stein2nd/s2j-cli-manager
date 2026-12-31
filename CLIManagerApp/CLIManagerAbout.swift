import CLIManagerUIComponents
import Foundation

/// About ウィンドウに渡す文言とバンドル内リソース名の定義。
enum CLIManagerAbout {
    static let licenseResourceName = "LICENSE.txt"
    static let acknowledgementsResourceName = "ACKNOWLEDGEMENTS.md"
    static let primaryLinkTitle = "GitHub Repository"
    static let primaryLinkURL = URL(string: "https://github.com/stein2nd/s2j-cli-manager")!

    static var markdown: String {
        "\(CLIManagerL10n.aboutMarkdown)\n\n---\n\n\(CLIManagerL10n.aboutAcknowledgementsGuidance)"
    }
}
