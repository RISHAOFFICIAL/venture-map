import SwiftUI

/// Search tab: native `.searchable` over the places already on your map.
/// It searches your logged events by location or neighborhood; it does
/// not pretend to discover new organizations.
///
/// Scope (see `EventScope`): the selected organization, all time —
/// or all organizations when none is selected. It deliberately does
/// not borrow the Map tab's date/type filters, which used to hide
/// places here with no filter controls on this tab to widen them.
/// The scope line under the list says which organization it covers.
struct LocationSearchView: View {
    @State private var query = ""

    let events: [CommunityEvent]
    /// Events saved under other organizations, so the empty state can
    /// say they exist instead of claiming there are no places at all.
    var otherOrganizationEventCount = 0
    /// E.g. "All time · All organizations" or "All time · Example Org".
    var scopeDescription = "All time"
    let onSelectEvent: (CommunityEvent) -> Void
    let onAddAtPlace: (String) -> Void
    var onAddEvent: (() -> Void)? = nil

    private var matchingEvents: [CommunityEvent] {
        let trimmedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedQuery.isEmpty else { return [] }
        return events.filter {
            $0.location.localizedCaseInsensitiveContains(trimmedQuery)
                || $0.neighborhood.localizedCaseInsensitiveContains(trimmedQuery)
                || $0.name.localizedCaseInsensitiveContains(trimmedQuery)
        }
    }

    var body: some View {
        NavigationStack {
            Group {
                if query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    if events.isEmpty {
                        if otherOrganizationEventCount > 0 {
                            ContentUnavailableView(
                                "No places for this organization yet",
                                systemImage: "mappin.slash",
                                description: Text(
                                    "\(CountText.events(otherOrganizationEventCount)) saved under another organization. "
                                        + "Switch organizations on the Map tab to search those places."
                                )
                            )
                        } else {
                            ContentUnavailableView(
                                "No places yet",
                                systemImage: "mappin.slash",
                                description: Text("Log an event and its place will be searchable here.")
                            )
                        }
                    } else {
                        SearchStartContent(
                            events: events,
                            scopeDescription: scopeDescription,
                            onSelectEvent: onSelectEvent
                        )
                    }
                } else if matchingEvents.isEmpty {
                    SearchEmptyContent(query: query) {
                        onAddAtPlace(query)
                    }
                } else {
                    SearchResultsContent(
                        events: matchingEvents,
                        scopeDescription: scopeDescription,
                        onSelectEvent: onSelectEvent
                    )
                }
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("Search")
            .searchable(text: $query, prompt: "Search your places or neighborhoods")
            .toolbar {
                if let onAddEvent {
                    ToolbarItem(placement: .primaryAction) {
                        Button(action: onAddEvent) {
                            Image(systemName: "plus")
                                .frame(width: 44, height: 44)
                        }
                        .accessibilityLabel("Add event")
                    }
                }
            }
        }
    }
}
