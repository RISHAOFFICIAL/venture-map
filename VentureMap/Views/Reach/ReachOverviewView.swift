import SwiftUI

/// The full-screen "Reach overview" sheet, opened by tapping `ReachCard`.
/// Shows totals, a ranked list of top locations, and a couple of simple
/// data-driven insights.
///
/// - **`@Environment(\.dismiss)`** reads a dismiss action from the
///   environment rather than being passed an explicit closure — SwiftUI
///   automatically provides this for any view presented via `.sheet`, so the
///   view can close itself without its parent wiring up an `onDismiss`
///   closure by hand.
/// - **`NavigationStack` + `NavigationLink`**: tapping a `TopLocationRow`
///   pushes `LocationEventsView` onto a navigation stack *inside* this sheet
///   — a totally independent stack from whatever navigation exists on the
///   rest of the app.
/// - **`topLocations`** is a computed property built with `Dictionary(grouping:by:)`
///   (grouping events by location name) followed by `.map` (turning each
///   group into a `LocationSummary`) and `.sorted` (ranking by people
///   reached, then event count) — a good example of chaining several
///   higher-order functions to turn raw data into exactly the shape a view
///   needs.
struct ReachOverviewView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    let events: [CommunityEvent]
    let onUpdateEvent: (CommunityEvent) -> Void
    var showsCloseButton = true
    var onAddEvent: (() -> Void)? = nil

    private var totalPeople: Int {
        events.reduce(0) { $0 + $1.peopleReached }
    }

    private var topLocations: [LocationSummary] {
        Dictionary(grouping: events, by: \.location)
            .map { location, events in
                LocationSummary(
                    location: location,
                    eventsCount: events.count,
                    peopleReached: events.reduce(0) { $0 + $1.peopleReached }
                )
            }
            .sorted {
                $0.peopleReached == $1.peopleReached
                    ? $0.eventsCount > $1.eventsCount
                    : $0.peopleReached > $1.peopleReached
            }
    }

    var body: some View {
        NavigationStack {
            List {
                // Scope, stated plainly: Reach counts every
                // organization, all time, unlike the Map tab's
                // filtered card. Dec 13 verification found the two
                // totals side by side with nothing explaining why
                // they differed.
                Section {
                    ReachOverviewMetrics(
                        totalPeople: totalPeople,
                        eventCount: events.count,
                        neighborhoodCount: Set(events.map(\.neighborhood)).count
                    )
                } header: {
                    Text("All time, all organizations")
                }

                // No locations to rank yet: the section stays hidden
                // rather than showing an empty header.
                if !topLocations.isEmpty {
                    Section("Top spots") {
                        ForEach(topLocations) { location in
                            NavigationLink {
                                LocationEventsView(
                                    location: location.location,
                                    events: events.filter { $0.location == location.location },
                                    onUpdateEvent: onUpdateEvent
                                )
                            } label: {
                                TopLocationRow(location: location)
                            }
                        }
                    }
                }

                if events.isEmpty {
                    Section("Get started") {
                        Label("Reach is the number of people your events touched. Log an event and your totals, top spots, and neighborhoods will build here.", systemImage: "chart.bar")
                        if let onAddEvent {
                            Button("Add Your First Event", action: onAddEvent)
                                .frame(minHeight: 44)
                        }
                    }
                }

                Section("What the data says") {
                    if events.isEmpty {
                        Label("No reach yet. Your first event starts the count.", systemImage: "mappin.and.ellipse")
                    } else {
                        Label("\(topLocations.first?.location ?? "Your community") is your highest-reach location.", systemImage: "mappin.and.ellipse")
                        Label("\(CountText.events(events.count)) logged all time.", systemImage: "arrow.down.doc")
                    }
                }
            }
            .navigationTitle("Reach overview")
            // The large title truncates to "Reach over..." at
            // accessibility sizes (Dec 13 AX5 capture); the inline
            // title stays whole there.
            .navigationBarTitleDisplayMode(
                dynamicTypeSize.isAccessibilitySize ? .inline : .large
            )
            .toolbar {
                if showsCloseButton {
                    ToolbarItem(placement: .cancellationAction) {
                        Button {
                            dismiss()
                        } label: {
                            Image(systemName: "xmark")
                                .frame(width: 44, height: 44)
                        }
                        .accessibilityLabel("Exit overview")
                    }
                }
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
