import SwiftUI

/// Lays out three `OverviewMetric` tiles. A small "composition" view
/// whose only job is to arrange other views.
///
/// At large text sizes the tiles stack vertically instead of sitting
/// in three columns: Dec 13 AX5 verification showed the columns
/// breaking "People reached" and "Neighborhoods" into hyphenated
/// fragments. This copies the `dynamicTypeSize` branch pattern from
/// `EditDetailRow`, starting one step earlier (`.xxxLarge`) because
/// "Neighborhoods" already outgrows a third of the screen there.
struct ReachOverviewMetrics: View {
    let totalPeople: Int
    let eventCount: Int
    let neighborhoodCount: Int

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var stacksVertically: Bool {
        dynamicTypeSize == .xxxLarge || dynamicTypeSize.isAccessibilitySize
    }

    var body: some View {
        if stacksVertically {
            VStack(alignment: .leading, spacing: 12) {
                OverviewMetric(
                    value: totalPeople.formatted(),
                    title: totalPeople == 1 ? "Person reached" : "People reached"
                )
                Divider()
                OverviewMetric(
                    value: eventCount.formatted(),
                    title: eventCount == 1 ? "Event" : "Events"
                )
                Divider()
                OverviewMetric(
                    value: neighborhoodCount.formatted(),
                    title: neighborhoodCount == 1 ? "Neighborhood" : "Neighborhoods"
                )
            }
            .padding(.vertical, 4)
        } else {
            HStack(alignment: .top, spacing: 10) {
                OverviewMetric(
                    value: totalPeople.formatted(),
                    title: totalPeople == 1 ? "Person reached" : "People reached"
                )
                OverviewMetric(
                    value: eventCount.formatted(),
                    title: eventCount == 1 ? "Event" : "Events"
                )
                OverviewMetric(
                    value: neighborhoodCount.formatted(),
                    title: neighborhoodCount == 1 ? "Neighborhood" : "Neighborhoods"
                )
            }
            .padding(.vertical, 4)
        }
    }
}
