import XCTest

/// macOS UI スモーク (ローカル `xcodebuild test` / Xcode)。CI 未組込み (Cozy Brew `CozyBrewUITests` 同型)
@MainActor
final class CLIManagerUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testLaunchShowsMainWindow() {
        let app = XCUIApplication()
        app.launch()

        let window = app.windows.firstMatch
        XCTAssertTrue(window.waitForExistence(timeout: 10))
    }
}
