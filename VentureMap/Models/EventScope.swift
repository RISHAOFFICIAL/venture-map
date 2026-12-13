import Foundation

/// Which events each tab counts, in one testable place.
///
/// Dec 13 simulator verification found Map showing 0 events and Search
/// showing no places while Reach showed 70 people / 9 events / 8
/// neighborhoods. The cause was scope, silently applied three
/// different ways:
///
/// - Reach counted every saved event, all time, all organizations.
/// - Map and Search counted only the selected organization inside the
///   map's date/type filters — and with no organization selected (the
///   sample businesses are stripped when demo data is off, stranding
///   their saved events), that filter matched nothing at all. "Clear
///   Filters" could not fix it, because the organization filter was
///   the one hiding everything.
///
/// The scopes are now explicit, labeled in the UI, and never strand
/// saved events:
///
/// - **Reach**: all organizations, all time. Unchanged totals; the
///   screen now says so. This also keeps it matching the reach
///   snapshot Siri reads.
/// - **Map**: the selected organization inside the date/type filters.
///   No organization selected means *all* organizations, so saved
///   events are visible instead of silently filtered to zero.
/// - **Search**: the selected organization (or all, when none is
///   selected), all time and all types — Search has no filter chips
///   of its own, so borrowing the map's hid places with no way to
///   widen them from that tab. Tapping a result widens the map
///   filters so the pin is actually there when the Map tab opens.
enum EventScope {
    /// Events for the selected organization. A nil selection is the
    /// "All organizations" view, not an empty one.
    static func organizationEvents(
        _ events: [CommunityEvent],
        selectedBusinessID: UUID?
    ) -> [CommunityEvent] {
        guard let selectedBusinessID else { return events }
        return events.filter { $0.businessID == selectedBusinessID }
    }

    /// Events the Map tab plots: organization scope plus the date and
    /// event-type filters.
    static func mapEvents(
        _ events: [CommunityEvent],
        selectedBusinessID: UUID?,
        timeRange: TimeRange,
        eventType: EventType?,
        now: Date = .now
    ) -> [CommunityEvent] {
        organizationEvents(events, selectedBusinessID: selectedBusinessID)
            .filter { event in
                timeRange.includes(event.date, now: now)
                    && (eventType == nil || event.eventType == eventType)
            }
    }

    /// Events the Search tab can find: organization scope, all time.
    static func searchEvents(
        _ events: [CommunityEvent],
        selectedBusinessID: UUID?
    ) -> [CommunityEvent] {
        organizationEvents(events, selectedBusinessID: selectedBusinessID)
    }

    /// Why the map is empty, so the empty state can say the true thing
    /// and offer a button that actually fixes it. Nil when the map
    /// has pins.
    enum MapEmptyReason: Equatable {
        /// Nothing saved anywhere yet.
        case noEventsYet
        /// Events exist, but none belong to the selected organization.
        /// The count is how many are saved under other organizations.
        case noEventsForOrganization(otherEventCount: Int)
        /// The organization scope has events; the date/type filters
        /// are hiding all of them. The count is how many are hidden.
        case filteredOut(hiddenEventCount: Int)
    }

    static func mapEmptyReason(
        _ events: [CommunityEvent],
        selectedBusinessID: UUID?,
        timeRange: TimeRange,
        eventType: EventType?,
        now: Date = .now
    ) -> MapEmptyReason? {
        let scoped = organizationEvents(events, selectedBusinessID: selectedBusinessID)
        let visible = mapEvents(
            events,
            selectedBusinessID: selectedBusinessID,
            timeRange: timeRange,
            eventType: eventType,
            now: now
        )
        guard visible.isEmpty else { return nil }
        if events.isEmpty {
            return .noEventsYet
        }
        if scoped.isEmpty {
            return .noEventsForOrganization(otherEventCount: events.count)
        }
        return .filteredOut(hiddenEventCount: scoped.count)
    }

    /// The map card's scope line, e.g. "Last 90 days" or
    /// "All time · Workshop", so its totals are never mistaken for
    /// the Reach tab's all-time totals.
    static func mapScopeTitle(timeRange: TimeRange, eventType: EventType?) -> String {
        guard let eventType else { return timeRange.scopeTitle }
        return "\(timeRange.scopeTitle) · \(eventType.title)"
    }
}
