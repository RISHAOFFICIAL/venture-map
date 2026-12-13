import SwiftUI

/// One stat tile ("18 · People reached") in the reach overview's metrics
/// row. Takes already-formatted strings rather than raw numbers, so this
/// view doesn't need to know anything about `CommunityEvent` at all — it
/// just displays whatever text it's given.
struct OverviewMetric: View {
    let value: String
    let title: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(value)
                .font(.title3.weight(.bold))
                .fixedSize(horizontal: false, vertical: true)
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        // One VoiceOver stop per stat ("70 People reached"), with the
        // singular title the caller picked for a count of 1.
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(value) \(title)")
    }
}
