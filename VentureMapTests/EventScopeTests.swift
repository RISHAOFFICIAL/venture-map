import XCTest
@testable import VentureMap

/// Covers the Dec 13, 2026 simulator-verification fixes that are
/// pure logic: count pluralization ("1 events" was shown and spoken
/// across Reach) and per-tab event scope (Map/Search showed 0 while
/// Reach showed 70/9/8 because saved events were stranded under an
/// organization no longer in the list).
final class EventScopeTests: XCTestCase {
    // A fixed "now" so date-filter tests never depend on run date.
    private let now = Date(timeIntervalSince1970: 1_700_000_000)
    private let orgA = UUID()
    private let orgB = UUID()

    private func event(
        businessID: UUID,
        daysAgo: Double,
        type: EventType = .communityEvent,
        location: String = "Campus Martius"
    ) -> CommunityEvent {
        CommunityEvent(
            name: "Event",
            businessID: businessID,
            neighborhood: "Downtown",
            location: location,
            peopleReached: 5,
            category: .red,
            eventType: type,
            date: now.addingTimeInterval(-daysAgo * 86_400),
            coordinate: .init(latitude: 42.3317, longitude: -83.0466)
        )
    }

    // MARK: - CountText pluralization

    func testCountTextSingularAndPlural() {
        XCTAssertEqual(CountText.events(0), "0 events")
        XCTAssertEqual(CountText.events(1), "1 event")
        XCTAssertEqual(CountText.events(2), "2 events")
        XCTAssertEqual(CountText.neighborhoods(1), "1 neighborhood")
        XCTAssertEqual(CountText.neighborhoods(8), "8 neighborhoods")
        XCTAssertEqual(CountText.people(1), "1 person")
        XCTAssertEqual(CountText.people(70), "70 people")
        XCTAssertEqual(CountText.places(1), "1 place")
        XCTAssertEqual(CountText.places(3), "3 places")
    }

    // MARK: - Organization scope

    func testNilSelectionMeansAllOrganizationsNotNone() {
        // The Dec 13 state: saved events exist, no organization
        // selected. They must stay visible, not filter to zero.
        let events = [event(businessID: orgA, daysAgo: 2),
                      event(businessID: orgB, daysAgo: 3)]
        XCTAssertEqual(
            EventScope.organizationEvents(events, selectedBusinessID: nil).count,
            2
        )
        XCTAssertEqual(
            EventScope.searchEvents(events, selectedBusinessID: nil).count,
            2
        )
    }

    func testSelectedOrganizationScopesMapAndSearch() {
        let events = [event(businessID: orgA, daysAgo: 2),
                      event(businessID: orgB, daysAgo: 3)]
        XCTAssertEqual(
            EventScope.organizationEvents(events, selectedBusinessID: orgA).count,
            1
        )
        XCTAssertEqual(
            EventScope.searchEvents(events, selectedBusinessID: orgB).count,
            1
        )
    }

    func testSearchIsAllTimeEvenWhenMapRangeHidesEvent() {
        // Search has no date filter; an old event stays findable
        // there while the 90-day map filter hides it.
        let events = [event(businessID: orgA, daysAgo: 200)]
        XCTAssertEqual(
            EventScope.searchEvents(events, selectedBusinessID: orgA).count,
            1
        )
        XCTAssertTrue(
            EventScope.mapEvents(
                events,
                selectedBusinessID: orgA,
                timeRange: .ninetyDays,
                eventType: nil,
                now: now
            ).isEmpty
        )
        XCTAssertEqual(
            EventScope.mapEvents(
                events,
                selectedBusinessID: orgA,
                timeRange: .allTime,
                eventType: nil,
                now: now
            ).count,
            1
        )
    }

    func testMapAppliesEventTypeFilter() {
        let events = [event(businessID: orgA, daysAgo: 2, type: .workshop),
                      event(businessID: orgA, daysAgo: 2, type: .communityEvent)]
        XCTAssertEqual(
            EventScope.mapEvents(
                events,
                selectedBusinessID: orgA,
                timeRange: .ninetyDays,
                eventType: .workshop,
                now: now
            ).count,
            1
        )
    }

    // MARK: - Map empty reasons

    func testEmptyReasonNoEventsYet() {
        XCTAssertEqual(
            EventScope.mapEmptyReason(
                [],
                selectedBusinessID: orgA,
                timeRange: .ninetyDays,
                eventType: nil,
                now: now
            ),
            .noEventsYet
        )
    }

    func testEmptyReasonOtherOrganization() {
        // Events exist but belong to another organization: the
        // empty state must not blame (or offer to clear) filters.
        let events = [event(businessID: orgB, daysAgo: 2),
                      event(businessID: orgB, daysAgo: 4)]
        XCTAssertEqual(
            EventScope.mapEmptyReason(
                events,
                selectedBusinessID: orgA,
                timeRange: .allTime,
                eventType: nil,
                now: now
            ),
            .noEventsForOrganization(otherEventCount: 2)
        )
    }

    func testEmptyReasonFilteredOut() {
        let events = [event(businessID: orgA, daysAgo: 200)]
        XCTAssertEqual(
            EventScope.mapEmptyReason(
                events,
                selectedBusinessID: orgA,
                timeRange: .ninetyDays,
                eventType: nil,
                now: now
            ),
            .filteredOut(hiddenEventCount: 1)
        )
    }

    func testEmptyReasonNilWhenMapHasPins() {
        let events = [event(businessID: orgA, daysAgo: 2)]
        XCTAssertNil(
            EventScope.mapEmptyReason(
                events,
                selectedBusinessID: nil,
                timeRange: .ninetyDays,
                eventType: nil,
                now: now
            )
        )
    }

    // MARK: - Scope titles

    func testMapScopeTitles() {
        XCTAssertEqual(
            EventScope.mapScopeTitle(timeRange: .ninetyDays, eventType: nil),
            "Last 90 days"
        )
        XCTAssertEqual(
            EventScope.mapScopeTitle(timeRange: .allTime, eventType: .workshop),
            "All time · Workshop"
        )
        XCTAssertEqual(TimeRange.allTime.title, "All time")
        XCTAssertTrue(TimeRange.allTime.includes(.distantPast, now: now))
    }
}
