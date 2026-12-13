import SwiftUI

/// Two dropdown-style filter menus (time range, event type) shown under the
/// home screen's header.
///
/// Both `@Binding` properties mean this view doesn't own the filter state —
/// it just reads and writes whatever `VentureMapHomeView` (via `HomeHeader`)
/// handed it. Selecting a menu item writes straight into the binding, which
/// immediately updates the parent's `@State` and re-filters the map.
///
/// At accessibility text sizes the two chips stack vertically: side
/// by side they outgrow the screen width and clip each other.
struct EventFilters: View {
    @Binding var timeRange: TimeRange
    @Binding var selectedEventType: EventType?

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 8) {
                dateRangeMenu
                eventTypeMenu
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            HStack(spacing: 8) {
                dateRangeMenu
                eventTypeMenu
                Spacer()
            }
        }
    }

    private var dateRangeMenu: some View {
        Menu {
            ForEach(TimeRange.allCases) { range in
                Button(range.title) { timeRange = range }
            }
        } label: {
            FilterChip(title: timeRange.title, isSelected: false, showsChevron: true)
        }
        .accessibilityLabel("Date range filter, \(timeRange.title)")
        .accessibilityHint("Double tap to choose a date range")
        .accessibilityAddTraits(.isButton)
    }

    private var eventTypeMenu: some View {
        Menu {
            Button("All event types") { selectedEventType = nil }
            ForEach(EventType.allCases) { type in
                Button(type.title) { selectedEventType = type }
            }
        } label: {
            FilterChip(
                title: selectedEventType?.title ?? "Event type",
                isSelected: selectedEventType != nil,
                showsChevron: true
            )
        }
        .accessibilityLabel("Event type filter, \(selectedEventType?.title ?? "all event types")")
        .accessibilityHint("Double tap to choose an event type")
        .accessibilityAddTraits(selectedEventType == nil ? .isButton : [.isButton, .isSelected])
    }
}
