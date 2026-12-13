import SwiftUI

/// Matching places, grouped by location with a real event count per place.
///
/// At accessibility text sizes each row stacks the place name, its
/// neighborhood/count line, and the reached total at full width,
/// instead of squeezing the name between the marker and chevron.
struct SearchResultsContent: View {
    let events: [CommunityEvent]
    var scopeDescription = "All time"
    let onSelectEvent: (CommunityEvent) -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var groups: [(location: String, events: [CommunityEvent])] {
        Dictionary(grouping: events, by: \.location)
            .map { (location: $0.key, events: $0.value.sorted { $0.date > $1.date }) }
            .sorted { $0.location < $1.location }
    }

    var body: some View {
        List {
            Section {
                ForEach(groups, id: \.location) { group in
                    Button {
                        if let first = group.events.first { onSelectEvent(first) }
                    } label: {
                        if dynamicTypeSize.isAccessibilitySize {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(group.location)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.primary)
                                    .fixedSize(horizontal: false, vertical: true)
                                Text("\(group.events.first?.neighborhood ?? "") · \(CountText.events(group.events.count))")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .fixedSize(horizontal: false, vertical: true)
                                Text("\(group.events.reduce(0) { $0 + $1.peopleReached }.formatted()) reached")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.secondary)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(Rectangle())
                        } else {
                            HStack(spacing: 11) {
                                EventMarker(
                                    count: group.events.reduce(0) { $0 + $1.peopleReached },
                                    color: group.events.first?.heatColor ?? .eventYellow,
                                    clusterCount: group.events.count > 1 ? group.events.count : nil
                                )
                                .accessibilityHidden(true)
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(group.location)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.primary)
                                        .fixedSize(horizontal: false, vertical: true)
                                    Text("\(group.events.first?.neighborhood ?? "") · \(CountText.events(group.events.count))")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                                .layoutPriority(1)
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(.tertiary)
                                    .accessibilityHidden(true)
                            }
                            .contentShape(Rectangle())
                        }
                    }
                    .buttonStyle(.plain)
                    .frame(minHeight: 44)
                    .accessibilityLabel("\(group.location), \(CountText.events(group.events.count))")
                }
            } header: {
                Text(CountText.places(groups.count))
            } footer: {
                Text(scopeDescription)
            }
        }
        .listStyle(.insetGrouped)
    }
}
