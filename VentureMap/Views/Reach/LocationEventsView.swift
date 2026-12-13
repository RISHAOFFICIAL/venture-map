import SwiftUI

/// A list of every event logged at one location, with its own local
/// `selectedEvent` state to drive an edit sheet — separate from whatever
/// selection state exists on the screen that pushed this view.
struct LocationEventsView: View {
    let location: String
    let events: [CommunityEvent]
    let onUpdateEvent: (CommunityEvent) -> Void
    @State private var selectedEvent: CommunityEvent?
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        List {
            Section(CountText.events(events.count)) {
                ForEach(events.sorted { $0.date > $1.date }) { event in
                    EventHistoryRow(event: event) {
                        selectedEvent = event
                    }
                }
            }
        }
        .navigationTitle(location)
        // A long place name truncates as a large title at
        // accessibility sizes; inline stays readable.
        .navigationBarTitleDisplayMode(
            dynamicTypeSize.isAccessibilitySize ? .inline : .large
        )
        .sheet(item: $selectedEvent) { event in
            EventDetailView(event: event, onSave: onUpdateEvent)
            .presentationDetents([.medium])
            .presentationDragIndicator(.visible)
        }
    }
}
