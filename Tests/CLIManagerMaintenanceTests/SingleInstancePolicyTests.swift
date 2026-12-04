import Foundation
import Testing

struct SingleInstancePolicyTests {
    private static var repoRoot: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
    }

    @Test func infoPlistProhibitsMultipleInstances() throws {
        let plistURL = Self.repoRoot.appendingPathComponent("CLIManagerApp/Info.plist")
        let data = try Data(contentsOf: plistURL)
        let object = try PropertyListSerialization.propertyList(from: data, format: nil)
        let dict = try #require(object as? [String: Any])
        #expect(dict["LSMultipleInstancesProhibited"] as? Bool == true)
    }
}
