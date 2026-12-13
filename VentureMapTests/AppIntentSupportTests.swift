import XCTest
@testable import VentureMap

/// Covers the pieces of the App Intents that can be tested without
/// Siri: the pending-action flag the home view consumes, the reach
/// snapshot Siri reads, and sign-out/deletion clearing both. The
/// intents themselves are thin wrappers over these stores.
final class AppIntentSupportTests: XCTestCase {
    private var defaults: UserDefaults!
    private var suiteName: String!
    private let start = Date(timeIntervalSince1970: 1_700_000_000)

    override func setUp() {
        super.setUp()
        suiteName = "AppIntentSupportTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    // MARK: - PendingAppActionStore

    func testSetThenConsumeReturnsActionExactlyOnce() {
        PendingAppActionStore.set(.addEvent, defaults: defaults, now: start)

        XCTAssertEqual(
            PendingAppActionStore.peek(defaults: defaults, now: start),
            .addEvent
        )
        XCTAssertEqual(
            PendingAppActionStore.consume(defaults: defaults, now: start),
            .addEvent
        )
        // Consumed means gone: a second consume (scenePhase and the
        // notification can both fire) must not reopen the sheet.
        XCTAssertNil(PendingAppActionStore.consume(defaults: defaults, now: start))
        XCTAssertNil(defaults.object(forKey: PendingAppActionStore.actionKey))
        XCTAssertNil(defaults.object(forKey: PendingAppActionStore.dateKey))
    }

    func testNewestRequestReplacesEarlierOne() {
        PendingAppActionStore.set(.addEvent, defaults: defaults, now: start)
        PendingAppActionStore.set(.openReach, defaults: defaults, now: start)

        XCTAssertEqual(
            PendingAppActionStore.consume(defaults: defaults, now: start),
            .openReach
        )
    }

    func testRequestStillValidAtLifetimeBoundary() {
        PendingAppActionStore.set(.addEvent, defaults: defaults, now: start)
        let boundary = start.addingTimeInterval(PendingAppActionStore.lifetime)

        XCTAssertEqual(
            PendingAppActionStore.peek(defaults: defaults, now: boundary),
            .addEvent
        )
    }

    func testExpiredRequestIsNotActedOnAndIsCleared() {
        PendingAppActionStore.set(.addEvent, defaults: defaults, now: start)
        let later = start.addingTimeInterval(PendingAppActionStore.lifetime + 1)

        XCTAssertNil(PendingAppActionStore.peek(defaults: defaults, now: later))
        XCTAssertNil(PendingAppActionStore.consume(defaults: defaults, now: later))
        XCTAssertNil(defaults.object(forKey: PendingAppActionStore.actionKey))
    }

    func testFutureTimestampIsNotTrusted() {
        PendingAppActionStore.set(.addEvent, defaults: defaults, now: start)
        let earlier = start.addingTimeInterval(-60)

        XCTAssertNil(PendingAppActionStore.peek(defaults: defaults, now: earlier))
    }

    func testUnknownStoredActionReadsAsNoRequest() {
        defaults.set("someFutureAction", forKey: PendingAppActionStore.actionKey)
        defaults.set(
            start.timeIntervalSince1970, forKey: PendingAppActionStore.dateKey
        )

        XCTAssertNil(PendingAppActionStore.consume(defaults: defaults, now: start))
        XCTAssertNil(defaults.object(forKey: PendingAppActionStore.actionKey))
    }

    func testMissingTimestampReadsAsNoRequest() {
        defaults.set(
            PendingAppAction.addEvent.rawValue,
            forKey: PendingAppActionStore.actionKey
        )

        XCTAssertNil(PendingAppActionStore.peek(defaults: defaults, now: start))
    }

    // MARK: - ReachSnapshot

    func testSnapshotRoundTripsThroughDefaults() {
        let snapshot = ReachSnapshot(
            totalPeople: 42,
            eventCount: 5,
            neighborhoodCount: 3,
            topLocation: "Campus Martius"
        )

        ReachSnapshotStore.save(snapshot, defaults: defaults)

        XCTAssertEqual(ReachSnapshotStore.load(defaults: defaults), snapshot)
        ReachSnapshotStore.clear(defaults: defaults)
        XCTAssertNil(ReachSnapshotStore.load(defaults: defaults))
    }

    func testDialogTextPluralizesAndNamesTopSpot() {
        let snapshot = ReachSnapshot(
            totalPeople: 42,
            eventCount: 5,
            neighborhoodCount: 3,
            topLocation: "Campus Martius"
        )

        XCTAssertEqual(
            snapshot.dialogText,
            "You've reached 42 people across 5 events in 3 neighborhoods. "
                + "Your top spot is Campus Martius."
        )
    }

    func testDialogTextSingularForms() {
        let snapshot = ReachSnapshot(
            totalPeople: 1,
            eventCount: 1,
            neighborhoodCount: 1,
            topLocation: "Clark Park"
        )

        XCTAssertEqual(
            snapshot.dialogText,
            "You've reached 1 person across 1 event in 1 neighborhood. "
                + "Your top spot is Clark Park."
        )
    }

    func testDialogTextWithNoEventsDoesNotInventATopSpot() {
        let snapshot = ReachSnapshot(
            totalPeople: 0,
            eventCount: 0,
            neighborhoodCount: 0,
            topLocation: nil
        )

        XCTAssertTrue(snapshot.dialogText.hasPrefix("No events logged yet"))
    }

    // MARK: - Sign-out and deletion

    func testSignOutClearsPendingActionAndReachSnapshot() {
        PendingAppActionStore.set(.addEvent, defaults: defaults, now: start)
        ReachSnapshotStore.save(
            ReachSnapshot(
                totalPeople: 42, eventCount: 5,
                neighborhoodCount: 3, topLocation: "Campus Martius"
            ),
            defaults: defaults
        )

        LocalProfileStore.signOut(defaults: defaults)

        XCTAssertNil(PendingAppActionStore.peek(defaults: defaults, now: start))
        XCTAssertNil(ReachSnapshotStore.load(defaults: defaults))
    }

    func testDeleteProfileClearsPendingActionAndReachSnapshot() {
        PendingAppActionStore.set(.openReach, defaults: defaults, now: start)
        ReachSnapshotStore.save(
            ReachSnapshot(
                totalPeople: 42, eventCount: 5,
                neighborhoodCount: 3, topLocation: "Campus Martius"
            ),
            defaults: defaults
        )

        LocalProfileStore.deleteProfile(defaults: defaults)

        for key in LocalProfileStore.intentKeys {
            XCTAssertNil(defaults.object(forKey: key), key)
        }
    }
}
