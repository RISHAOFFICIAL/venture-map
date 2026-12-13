import SwiftUI

/// The floating stats card pinned to the bottom of the map, showing a quick
/// summary and legend. Tapping it (handled by the parent — see
/// `VentureMapHomeView`, which wraps this in a `Button`) opens the full
/// `ReachOverviewView`.
///
/// The card totals only the events the map is showing, so it carries
/// its scope ("Last 90 days") next to the count. Without that line
/// its numbers read as contradictions of the Reach tab's all-time,
/// all-organizations totals (Dec 13 verification: card 0, Reach 70).
///
/// At accessibility text sizes the card shrinks instead of clipping:
/// Dec 13 AX5 capture showed it reduced to text fragments behind the
/// empty-state card. The legend hides, the number/label stack, and
/// every line wraps at full width.
struct ReachCard: View {
    let events: [CommunityEvent]
    /// What these totals cover, e.g. "Last 90 days" or
    /// "All time · Workshop" (see `EventScope.mapScopeTitle`).
    var scopeTitle: String = "All time"

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var totalPeople: Int {
        events.reduce(0) { $0 + $1.peopleReached }
    }

    // `Set(events.map(\.neighborhood)).count` turns the event list
    // into just its neighborhood names, then a `Set` automatically
    // drops duplicates — a quick way to count "how many distinct
    // neighborhoods" without writing a loop.
    private var summaryLine: String {
        "\(CountText.events(events.count)) across "
            + "\(CountText.neighborhoods(Set(events.map(\.neighborhood)).count))"
            + " · \(scopeTitle)"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: dynamicTypeSize.isAccessibilitySize ? 6 : 16) {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 2) {
                    Text(totalPeople.formatted())
                        .font(.title.weight(.bold))
                    Text(totalPeople == 1 ? "person reached" : "people reached")
                        .font(.subheadline.weight(.semibold))
                        .fixedSize(horizontal: false, vertical: true)
                }
            } else {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(totalPeople.formatted())
                        .font(.largeTitle.weight(.bold))
                    Text(totalPeople == 1 ? "person reached" : "people reached")
                        .font(.headline)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            Text(summaryLine)
                .font(.caption)
                .foregroundStyle(.white.opacity(0.9))
                .fixedSize(horizontal: false, vertical: true)

            if !dynamicTypeSize.isAccessibilitySize {
                HStack(spacing: 16) {
                    ReachLegend(color: .eventRed, title: "10+ reached")
                    ReachLegend(color: .eventOrange, title: "4–9 reached")
                    ReachLegend(color: .eventYellow, title: "1–3 reached")
                }
            }
        }
        .padding(dynamicTypeSize.isAccessibilitySize ? 12 : 16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .foregroundStyle(.white)
        .background(Color.black.opacity(0.84), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}
