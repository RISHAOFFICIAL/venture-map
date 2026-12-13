import SwiftUI

/// One row in the "Top spots" list on `ReachOverviewView`, built from a
/// derived `LocationSummary` rather than a raw `CommunityEvent`.
///
/// At large text sizes the row stacks: Dec 13 AX5 verification showed
/// "Campus Martius" squeezed into a narrow column beside the reached
/// count, breaking mid-word ("Ca / mpu / s"). Stacked, the place name
/// gets the full row width and the counts sit under it.
struct TopLocationRow: View {
    let location: LocationSummary

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var stacksVertically: Bool {
        dynamicTypeSize == .xxxLarge || dynamicTypeSize.isAccessibilitySize
    }

    var body: some View {
        Group {
            if stacksVertically {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Image(systemName: "mappin.circle.fill")
                            .font(.title2)
                            .foregroundStyle(Color.ventureGreen)
                            .accessibilityHidden(true)
                        Text(location.location)
                            .font(.body.weight(.semibold))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Text(CountText.events(location.eventsCount))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text("\(location.peopleReached.formatted()) reached")
                        .font(.subheadline.weight(.semibold))
                }
            } else {
                HStack {
                    Image(systemName: "mappin.circle.fill")
                        .font(.title2)
                        .foregroundStyle(Color.ventureGreen)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(location.location)
                            .font(.body.weight(.semibold))
                            .fixedSize(horizontal: false, vertical: true)
                        Text(CountText.events(location.eventsCount))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .layoutPriority(1)
                    Spacer()
                    Text("\(location.peopleReached.formatted()) reached")
                        .font(.subheadline.weight(.semibold))
                }
            }
        }
        // One VoiceOver stop with correct pluralization ("Eastern
        // Market, 1 event, 14 reached" — not "1 events").
        .accessibilityElement(children: .combine)
        .accessibilityLabel(
            "\(location.location), \(CountText.events(location.eventsCount)), \(location.peopleReached.formatted()) reached"
        )
    }
}
