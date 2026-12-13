import SwiftUI

/// One row in a location's event history list (`LocationEventsView`),
/// wrapped entirely in a `Button` so tapping anywhere on the row triggers
/// `onEdit` — a common way to make a whole custom row tappable, rather than
/// relying on `List`'s built-in row-selection behavior.
///
/// At accessibility text sizes the side-by-side pairs stack, so the
/// event type, reached count, and neighborhood each get the full row
/// width instead of squeezing each other mid-word.
struct EventHistoryRow: View {
    let event: CommunityEvent
    let onEdit: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Button(action: onEdit) {
            VStack(alignment: .leading, spacing: 8) {
                Text(event.name)
                    .font(.headline)
                    .foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)

                if dynamicTypeSize.isAccessibilitySize {
                    Label(event.eventType.title, systemImage: "calendar")
                        .font(.subheadline.weight(.semibold))
                    Text("\(event.peopleReached.formatted()) reached")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(Color.ventureGreen)
                } else {
                    HStack {
                        Label(event.eventType.title, systemImage: "calendar")
                            .font(.subheadline.weight(.semibold))
                        Spacer()
                        Text("\(event.peopleReached.formatted()) reached")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(Color.ventureGreen)
                    }
                }

                Text(event.date, format: .dateTime.month(.abbreviated).day().year().hour().minute())
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)

                if dynamicTypeSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: 4) {
                        Label(event.neighborhood, systemImage: "mappin")
                        Label("Event details", systemImage: "info.circle")
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                } else {
                    HStack(spacing: 12) {
                        Label(event.neighborhood, systemImage: "mappin")
                        Label("Event details", systemImage: "info.circle")
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
            }
            .padding(.vertical, 4)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
