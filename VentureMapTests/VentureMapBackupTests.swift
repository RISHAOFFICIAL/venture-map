import XCTest
@testable import VentureMap

final class VentureMapBackupTests: XCTestCase {
    func testBackupRoundTripsProfileOrganizationsAndEvents() throws {
        let organization = Business(name: "Example Org", location: "Detroit, MI")
        let event = CommunityEvent(
            name: "Resource Fair",
            businessID: organization.id,
            neighborhood: "Downtown",
            location: "Campus Martius",
            peopleReached: 18,
            category: .red,
            eventType: .communityEvent,
            date: Date(timeIntervalSince1970: 1_700_000_000),
            coordinate: .init(latitude: 42.3317, longitude: -83.0466),
            pointOfContact: "Sam",
            phoneNumber: "313-555-0100",
            email: "sam@example.com"
        )
        let backup = VentureMapBackup(
            exportedAt: Date(timeIntervalSince1970: 1_700_100_000),
            organizationName: "Example Org",
            email: "hello@example.com",
            location: "Detroit, MI",
            outreachFocus: "Digital skills",
            organizations: [organization],
            selectedOrganizationID: organization.id,
            events: [.init(event: event)]
        )

        let decoded = try VentureMapBackup.decode(from: backup.encoded())

        XCTAssertEqual(decoded, backup)
        XCTAssertEqual(decoded.events.first?.makeEvent().name, "Resource Fair")
        XCTAssertEqual(decoded.events.first?.makeEvent().businessID, organization.id)
        XCTAssertTrue(decoded.suggestedFileName.hasPrefix("VentureMap-Backup-"))
    }

    func testDecodeRejectsNonBackupAndFutureVersion() throws {
        XCTAssertThrowsError(try VentureMapBackup.decode(from: Data("{}".utf8)))

        var future = VentureMapBackup(
            organizationName: "Org",
            email: "",
            location: "",
            outreachFocus: "",
            organizations: [],
            selectedOrganizationID: nil,
            events: []
        )
        future.version = VentureMapBackup.currentVersion + 1
        XCTAssertThrowsError(try VentureMapBackup.decode(from: future.encoded()))
    }
}
