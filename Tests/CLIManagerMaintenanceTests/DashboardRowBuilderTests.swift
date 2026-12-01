import CLIManagerMaintenance
import Foundation
import S2JMaintenanceStore
import Testing

@Test func brewRowMapsThreeMetrics() throws {
    let url = try #require(
        Bundle.module.url(forResource: "brew-snapshot", withExtension: "json", subdirectory: "Fixtures")
    )
    let data = try Data(contentsOf: url)
    let decoder = JSONDecoder()
    decoder.dateDecodingStrategy = .iso8601
    let snapshot = try decoder.decode(MaintenanceSnapshot.self, from: data)
    let row = DashboardRowBuilder.brewRow(from: snapshot.slices.brew, userState: nil)
    #expect(row.outdatedCount == 2)
    #expect(row.warningCount == 1)
    #expect(row.warningCount != nil)
    #expect(row.securityCount == 0)
}

@Test func npmRowHasNoWarningsLabel() {
    let row = DashboardRowBuilder.npmRow(from: nil, userState: nil)
    #expect(row.warningCount == nil)
    #expect(row.unavailable)
}
