import Foundation

/// Owns the UserDefaults keys for Venture Map's current local profile.
///
/// There is no remote account service yet, so signing out ends the local
/// session without erasing the profile, businesses, or events. Deleting the
/// profile is the destructive path: it removes every profile-owned default,
/// including the saved sign-in shortcut and saved businesses. Saved events
/// live in SwiftData and are deleted by `VentureMapHomeView`, which owns the
/// model context. Device preferences such as the completed-tour flag are not
/// profile data and intentionally survive both actions.
///
/// The App Intent leftovers (a pending shortcut request and the reach
/// snapshot Siri reads) are cleared by *both* actions: they describe the
/// session that just ended, and a signed-out phone should neither open a
/// stale sheet for the next person nor read the last profile's totals
/// aloud. Signing back in republishes the snapshot from the home view.
enum LocalProfileStore {
    static let sessionKeys = [
        "hasEnteredVentureMap",
        "staysSignedIn"
    ]

    static let savedAccountKeys = [
        "savedAccountOrganization",
        "savedAccountEmail"
    ]

    static let profileKeys = [
        "accountOrganization",
        "accountEmail",
        "accountLocation",
        "venturemap.savedBusinesses",
        "venturemap.selectedBusinessID"
    ]

    /// Keys owned by the App Intents (see `PendingAppActionStore` and
    /// `ReachSnapshotStore`), cleared on sign-out and deletion alike.
    static let intentKeys = [
        PendingAppActionStore.actionKey,
        PendingAppActionStore.dateKey,
        ReachSnapshotStore.snapshotKey
    ]

    /// Ends the current session and returns the app to its splash screen.
    /// A remembered account is kept only when the person had chosen
    /// "Stay signed in"; otherwise the one-tap shortcut is forgotten too.
    static func signOut(defaults: UserDefaults = .standard) {
        if !defaults.bool(forKey: "staysSignedIn") {
            savedAccountKeys.forEach(defaults.removeObject(forKey:))
        }
        sessionKeys.forEach(defaults.removeObject(forKey:))
        intentKeys.forEach(defaults.removeObject(forKey:))
    }

    /// Removes all local profile data from UserDefaults. The caller also
    /// deletes the profile's SwiftData events before returning to splash.
    static func deleteProfile(defaults: UserDefaults = .standard) {
        (sessionKeys + savedAccountKeys + profileKeys + intentKeys)
            .forEach(defaults.removeObject(forKey:))
    }
}
