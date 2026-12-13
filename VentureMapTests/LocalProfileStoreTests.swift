import XCTest
@testable import VentureMap

final class LocalProfileStoreTests: XCTestCase {
    private var defaults: UserDefaults!
    private var suiteName: String!

    override func setUp() {
        super.setUp()
        suiteName = "LocalProfileStoreTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)
        seedProfile()
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    private func seedProfile() {
        defaults.set(true, forKey: "hasEnteredVentureMap")
        defaults.set(false, forKey: "staysSignedIn")
        defaults.set("Example Org", forKey: "savedAccountOrganization")
        defaults.set("person@example.com", forKey: "savedAccountEmail")
        defaults.set("Example Org", forKey: "accountOrganization")
        defaults.set("person@example.com", forKey: "accountEmail")
        defaults.set("Detroit, MI", forKey: "accountLocation")
        defaults.set(Data([1]), forKey: "venturemap.savedBusinesses")
        defaults.set(UUID().uuidString, forKey: "venturemap.selectedBusinessID")
        defaults.set(true, forKey: "venturemap.tourDone.v2")
    }

    func testSignOutClearsSessionAndForgottenShortcutButKeepsProfile() {
        LocalProfileStore.signOut(defaults: defaults)

        XCTAssertNil(defaults.object(forKey: "hasEnteredVentureMap"))
        XCTAssertNil(defaults.object(forKey: "staysSignedIn"))
        XCTAssertNil(defaults.object(forKey: "savedAccountOrganization"))
        XCTAssertNil(defaults.object(forKey: "savedAccountEmail"))
        XCTAssertEqual(defaults.string(forKey: "accountOrganization"), "Example Org")
        XCTAssertNotNil(defaults.data(forKey: "venturemap.savedBusinesses"))
        XCTAssertTrue(defaults.bool(forKey: "venturemap.tourDone.v2"))
    }

    func testSignOutKeepsRememberedAccountWhenStaySignedInWasChosen() {
        defaults.set(true, forKey: "staysSignedIn")

        LocalProfileStore.signOut(defaults: defaults)

        XCTAssertNil(defaults.object(forKey: "hasEnteredVentureMap"))
        XCTAssertNil(defaults.object(forKey: "staysSignedIn"))
        XCTAssertEqual(defaults.string(forKey: "savedAccountOrganization"), "Example Org")
        XCTAssertEqual(defaults.string(forKey: "savedAccountEmail"), "person@example.com")
    }

    func testDeleteProfileClearsProfileDataButKeepsDevicePreference() {
        defaults.set(true, forKey: "staysSignedIn")

        LocalProfileStore.deleteProfile(defaults: defaults)

        for key in LocalProfileStore.sessionKeys
            + LocalProfileStore.savedAccountKeys
            + LocalProfileStore.profileKeys {
            XCTAssertNil(defaults.object(forKey: key), key)
        }
        XCTAssertTrue(defaults.bool(forKey: "venturemap.tourDone.v2"))
    }
}
