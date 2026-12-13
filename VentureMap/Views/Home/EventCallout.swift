import SwiftUI

/// The floating info card that appears above a map pin when it's tapped,
/// listing the most recent events at that location.
///
/// At accessibility text sizes the card's contents scroll inside a
/// capped height instead of growing over the header and filters, and
/// each event row stacks its reached count under the event name.
struct EventCallout: View {
    let cluster: LocationCluster
    let onSelectEvent: (CommunityEvent) -> Void
    let onShowAll: () -> Void
    let onDismiss: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    // Computed on every read: take the cluster's events, newest first, and
    // keep at most 3. Because this is a computed property (not stored),
    // it's always in sync with `cluster.events` — there's nothing to
    // manually refresh.
    private var recentEvents: [CommunityEvent] {
        Array(cluster.events.sorted { $0.date > $1.date }.prefix(3))
    }

    var body: some View {
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                ScrollView {
                    cardContent
                }
                .frame(maxHeight: 440)
            } else {
                cardContent
            }
        }
        .frame(maxWidth: 560)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(.white.opacity(0.15), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.25), radius: 14, y: 6)
        .transition(.scale(scale: 0.9, anchor: .bottom).combined(with: .opacity))
    }

    private var cardContent: some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack(alignment: .topTrailing) {
                LinearGradient(
                    colors: [cluster.heatColor, cluster.heatColor.opacity(0.6)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .frame(height: 56)
                .overlay {
                    Image(systemName: "mappin.circle.fill")
                        .font(.system(size: 28))
                        .foregroundStyle(.white)
                        .accessibilityHidden(true)
                }

                Button(action: onDismiss) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title3)
                        .foregroundStyle(.white, .black.opacity(0.4))
                }
                .frame(width: 44, height: 44)
                .accessibilityLabel("Close place card")
            }

            VStack(alignment: .leading, spacing: 10) {
                Text(cluster.location)
                    .font(.headline)
                    .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 2)
                    .fixedSize(horizontal: false, vertical: true)
                Text("\(CountText.events(cluster.events.count)) · \(cluster.totalPeopleReached.formatted()) reached")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)

                Divider()

                VStack(alignment: .leading, spacing: 10) {
                    ForEach(recentEvents) { event in
                        Button {
                            onSelectEvent(event)
                        } label: {
                            if dynamicTypeSize.isAccessibilitySize {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(event.name)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.primary)
                                        .fixedSize(horizontal: false, vertical: true)
                                    Text(event.date, format: .dateTime.month(.abbreviated).day().year())
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                    Text("\(CountText.people(event.peopleReached)) reached")
                                        .font(.subheadline.weight(.bold))
                                        .foregroundStyle(Color.ventureGreen)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .contentShape(Rectangle())
                            } else {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(event.name)
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundStyle(.primary)
                                            .lineLimit(2)
                                        Text(event.date, format: .dateTime.month(.abbreviated).day().year())
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    Text("\(event.peopleReached.formatted())")
                                        .font(.subheadline.weight(.bold))
                                        .foregroundStyle(Color.ventureGreen)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                        .frame(minHeight: 44)
                        .accessibilityLabel("\(event.name), \(CountText.people(event.peopleReached)) reached")
                    }
                }

                if cluster.events.count > recentEvents.count {
                    Button("View all \(CountText.events(cluster.events.count))", action: onShowAll)
                        .font(.subheadline.weight(.semibold))
                        .frame(minHeight: 44)
                }
            }
            .padding(14)
        }
    }
}
