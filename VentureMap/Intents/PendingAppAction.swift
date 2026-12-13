import Foundation

/// Something an App Intent asked the app to do once it is on screen:
/// open the Add Event sheet, or land on the Reach tab.
///
/// Why a stored flag instead of the intent driving the UI directly?
/// An intent's `perform()` runs outside SwiftUI — it has no access to
/// `VentureMapHomeView`'s `@State`, and it may run before that view
/// even exists (cold launch) or while the splash/profile gate is still
/// up (signed out, or a guest who has not entered yet). So the intent
/// only *records* the request here, and the home view *consumes* it
/// when it is actually able to act. Nothing is faked in between: if
/// the person still has to sign in or continue as a guest, the request
/// simply waits at the gate and the sheet opens once they are in.
///
/// The request carries a timestamp and expires after `lifetime`. That
/// keeps an abandoned request ("Log outreach…" said at the splash,
/// then the phone put away) from popping a sheet open on some later,
/// unrelated launch.
nonisolated enum PendingAppAction: String, Equatable, Sendable {
    case addEvent
    case openReach
}

/// Reads and writes the one pending `PendingAppAction` in UserDefaults.
///
/// UserDefaults is the right store for this: the intent and the app run
/// in the same process/target (no widget extension, no app group), and
/// the flag has to survive the gap between `perform()` and the home
/// view appearing — including across the splash hold.
///
/// `nonisolated` because this project defaults every type to the main
/// actor (`SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`), but an intent's
/// `perform()` is explicitly *not* main-actor isolated. UserDefaults
/// itself is thread-safe, so opting out here is honest, not a shortcut.
///
/// Every function takes the defaults (and the clock) as a parameter
/// with a production default, the same pattern `LocalProfileStore`
/// uses, so tests can run against a throwaway suite.
nonisolated enum PendingAppActionStore {
    static let actionKey = "venturemap.pendingAppAction"
    static let dateKey = "venturemap.pendingAppActionDate"

    /// How long a request stays valid. Long enough to sign up or sign
    /// in at the gate after invoking the shortcut; short enough that a
    /// forgotten request never surprises anyone later.
    static let lifetime: TimeInterval = 15 * 60

    /// Records a request, replacing any earlier one — the newest ask
    /// is the one the person means.
    static func set(
        _ action: PendingAppAction,
        defaults: UserDefaults = .standard,
        now: Date = .now
    ) {
        defaults.set(action.rawValue, forKey: actionKey)
        defaults.set(now.timeIntervalSince1970, forKey: dateKey)
    }

    /// The pending request if there is a valid one, without clearing
    /// it. `ContentView` peeks to decide whether a returning user can
    /// skip the splash hold; the home view is what consumes.
    static func peek(
        defaults: UserDefaults = .standard,
        now: Date = .now
    ) -> PendingAppAction? {
        guard let rawValue = defaults.string(forKey: actionKey),
              let action = PendingAppAction(rawValue: rawValue),
              defaults.object(forKey: dateKey) != nil
        else { return nil }
        let age = now.timeIntervalSince1970 - defaults.double(forKey: dateKey)
        // A future timestamp (clock change) is as untrustworthy as an
        // expired one; both read as "no request".
        guard age >= 0, age <= lifetime else { return nil }
        return action
    }

    /// Returns the pending request and clears it, so it is acted on
    /// exactly once. An expired or unrecognized request is cleared
    /// too and returns nil — consuming is also the cleanup.
    @discardableResult
    static func consume(
        defaults: UserDefaults = .standard,
        now: Date = .now
    ) -> PendingAppAction? {
        let action = peek(defaults: defaults, now: now)
        clear(defaults: defaults)
        return action
    }

    /// Drops any pending request. Sign-out and profile deletion call
    /// this (via `LocalProfileStore`) so one profile's request never
    /// lands in the next session.
    static func clear(defaults: UserDefaults = .standard) {
        defaults.removeObject(forKey: actionKey)
        defaults.removeObject(forKey: dateKey)
    }
}

extension Notification.Name {
    /// Posted by an intent right after it records a pending action.
    ///
    /// The flag alone is not quite enough: on a warm launch the home
    /// view is already on screen, so its `onAppear` will not fire
    /// again, and `scenePhase` may turn active before `perform()` has
    /// written the flag. The notification covers that ordering — the
    /// home view hears it and consumes. On a cold launch nobody is
    /// listening yet, which is fine: the flag is still there for
    /// `onAppear`. Consuming is idempotent, so hearing both signals
    /// is harmless.
    static let ventureMapPendingAppAction =
        Notification.Name("venturemap.pendingAppActionPosted")
}
