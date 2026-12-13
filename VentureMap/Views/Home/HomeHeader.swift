import SwiftUI

/// Controls that float over the Map tab: the active-business picker and
/// the filter row. Primary destinations live in the native tab bar, and
/// Add Event lives in each tab's toolbar.
struct HomeHeader: View {
    @Binding var timeRange: TimeRange
    @Binding var selectedEventType: EventType?
    let businesses: [Business]
    // Nil means the "All organizations" view (see `EventScope`), or
    // that the account has no business yet — then the center control
    // routes to the Profile tab, where the first business is added.
    @Binding var selectedBusinessID: UUID?
    /// Offer "All organizations" in the picker. The home view turns
    /// this on when there is more than one organization, when saved
    /// events belong to an organization no longer in the list, or
    /// when All organizations is already the current view — so those
    /// events always have a way back onto the map.
    var showsAllOrganizationsOption = false
    let onOpenProfile: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var selectedName: String {
        businesses.first(where: { $0.id == selectedBusinessID })?.name
            ?? "All organizations"
    }

    var body: some View {
        VStack(spacing: 10) {
            HStack {
                Spacer()

                if businesses.isEmpty {
                    Button(action: onOpenProfile) {
                        HStack(spacing: 5) {
                            Text("Add organization")
                                .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 1)
                                .multilineTextAlignment(.center)
                                .fixedSize(horizontal: false, vertical: true)
                            Image(systemName: "plus")
                                .font(.caption.weight(.bold))
                                .accessibilityHidden(true)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .frame(minHeight: 44)
                        .background(.thinMaterial, in: Capsule())
                    }
                    .accessibilityLabel("Add your organization")
                } else {
                    Menu {
                        if showsAllOrganizationsOption {
                            Button("All organizations") {
                                selectedBusinessID = nil
                            }
                        }
                        ForEach(businesses) { business in
                            Button(business.name) {
                                selectedBusinessID = business.id
                            }
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Text(selectedName)
                                .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 1)
                                .multilineTextAlignment(.center)
                                .fixedSize(horizontal: false, vertical: true)
                            Image(systemName: "chevron.down")
                                .font(.caption.weight(.bold))
                                .accessibilityHidden(true)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .frame(minHeight: 44)
                        .background(.thinMaterial, in: Capsule())
                    }
                    .accessibilityLabel("Choose active organization, currently \(selectedName)")
                }

                Spacer()
            }

            EventFilters(
                timeRange: $timeRange,
                selectedEventType: $selectedEventType
            )
        }
        .font(.subheadline.weight(.semibold))
        .foregroundStyle(.primary)
    }
}
