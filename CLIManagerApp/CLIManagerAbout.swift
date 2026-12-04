import Foundation

/// About ウィンドウに渡す文言とバンドル内リソース名の定義。
enum CLIManagerAbout {
    static let licenseResourceName = "LICENSE.txt"
    static let acknowledgementsResourceName = "ACKNOWLEDGEMENTS.md"
    static let primaryLinkTitle = "GitHub Repository"
    static let primaryLinkURL = URL(string: "https://github.com/stein2nd/s2j-cli-manager")!

    static let markdown = """
    A macOS GUI for managing, updating, and auditing CLI development tools across npm and Composer globals.
    """
}
