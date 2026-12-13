import SwiftUI

/// What `ProfileView` shows instead of the real profile form when browsing
/// as a guest: a note that they're in guest mode, a tappable list of things
/// to try, and sign in/sign up buttons.
struct GuestProfilePrompt: View {
    let onSelectFeature: (GuestFeature) -> Void
    let onSignIn: () -> Void
    let onSignUp: () -> Void

    var body: some View {
        List {
            Section {
                VStack(spacing: 14) {
                    VentureMapLogo(size: 64)
                    VStack(spacing: 6) {
                        Text("You're in Guest Mode")
                            .font(.title3.weight(.bold))
                        Text("Explore Venture Map with practice data. Create a profile on this device to track your real community reach.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .listRowBackground(Color.clear)
            }

            Section("What you can do") {
                featureButton(.exploreMap) {
                    GuestFeatureRow(
                        icon: "map.fill",
                        tint: Color.ventureGreen,
                        title: "Explore the map",
                        subtitle: "Tap pins to see sample events"
                    )
                }
                featureButton(.addEvent) {
                    GuestFeatureRow(
                        icon: "plus.circle.fill",
                        tint: Color.ventureGreen,
                        title: "Try adding events",
                        subtitle: "Events added as a guest are never saved"
                    )
                }
                featureButton(.checkReach) {
                    GuestFeatureRow(
                        icon: "chart.bar.fill",
                        tint: Color.ventureGreen,
                        title: "Check your reach",
                        subtitle: "See how outreach stats work"
                    )
                }
                featureButton(.replayTour) {
                    GuestFeatureRow(
                        icon: "play.circle.fill",
                        tint: Color.ventureGreen,
                        title: "Practice your first log",
                        subtitle: "Walk through the app again"
                    )
                }
                featureButton(.saveProgress) {
                    GuestFeatureRow(
                        icon: "lock.fill",
                        tint: Color.ventureGreen,
                        title: "Save your progress",
                        subtitle: "Create a profile to keep real data on this device",
                        isLocked: true
                    )
                }
            }

            LegalAndSupportSection()

            Section {
                Button("Open my profile", action: onSignIn)
                    .frame(maxWidth: .infinity, minHeight: 44)
                Button("Create profile", action: onSignUp)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .foregroundStyle(.secondary)
            }
        }
    }

    /// Wraps a row in a plain button that reports which feature was tapped.
    private func featureButton<Row: View>(_ feature: GuestFeature, @ViewBuilder row: () -> Row) -> some View {
        Button {
            onSelectFeature(feature)
        } label: {
            row()
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
