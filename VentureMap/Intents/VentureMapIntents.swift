import AppIntents
import Foundation

/// Venture Map's signature App Intents: the actions Siri, Shortcuts,
/// Spotlight, and the Action button can offer without anyone building
/// a shortcut by hand. `VentureMapShortcuts` below registers the
/// spoken phrases; the intents themselves stay deliberately thin.
///
/// The shape to notice: no intent touches SwiftUI state or SwiftData.
/// The two that open the app record a `PendingAppAction` and post a
/// notification, and the home view does the actual presenting once it
/// is on screen and past the splash/profile gate. The one that
/// answers aloud reads the `ReachSnapshot` the app keeps current.
/// That keeps every intent honest in the states the app can really be
/// in — signed in, guest practice mode, or not entered yet — instead
/// of pretending a save happened.
///
/// These live in the main app target on purpose: no widget extension
/// and no app group are needed for app shortcuts, and UserDefaults is
/// shared because intent and UI are the same app.
///
/// `nonisolated` on each type: this project defaults declarations to
/// the main actor, but `AppIntent`'s requirements (title, perform)
/// are nonisolated, so an intent type must opt out to conform.

/// "Log outreach in Venture Map" — opens the app straight into the
/// Add Event sheet (or to the gate first, if nobody has entered yet).
nonisolated struct LogOutreachIntent: AppIntent {
    static let title: LocalizedStringResource = "Log Outreach"
    static let description = IntentDescription(
        "Open Venture Map to log a new outreach event."
    )
    /// Bring the app to the foreground; the sheet itself is presented
    /// by the home view consuming the pending action.
    static let openAppWhenRun = true

    func perform() async throws -> some IntentResult {
        PendingAppActionStore.set(.addEvent)
        NotificationCenter.default.post(
            name: .ventureMapPendingAppAction, object: nil
        )
        return .result()
    }
}

/// "Open my reach in Venture Map" — opens the app on the Reach tab.
nonisolated struct OpenReachIntent: AppIntent {
    static let title: LocalizedStringResource = "Open My Reach"
    static let description = IntentDescription(
        "Open Venture Map on your reach overview."
    )
    static let openAppWhenRun = true

    func perform() async throws -> some IntentResult {
        PendingAppActionStore.set(.openReach)
        NotificationCenter.default.post(
            name: .ventureMapPendingAppAction, object: nil
        )
        return .result()
    }
}

/// "Show my reach in Venture Map" — answers aloud from the snapshot,
/// without opening the app. Totals are profile data, so this one asks
/// for device authentication first: a locked phone should not read
/// someone's outreach numbers to whoever is holding it.
nonisolated struct ReachSummaryIntent: AppIntent {
    static let title: LocalizedStringResource = "My Reach"
    static let description = IntentDescription(
        "Hear how many people your events have reached, without opening Venture Map."
    )
    static let authenticationPolicy: IntentAuthenticationPolicy =
        .requiresLocalDeviceAuthentication

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let text = ReachSnapshotStore.load()?.dialogText
            ?? ReachSnapshot.noSnapshotDialogText
        return .result(dialog: IntentDialog(stringLiteral: text))
    }
}

/// The phrases Siri and Spotlight match, registered automatically
/// when the app is installed — no setup by the user. Every phrase
/// must name the app (`\(.applicationName)`), which is also what
/// keeps "log outreach" from colliding with other apps' shortcuts.
///
/// One intent carries both "log outreach" and "add an event" phrasing
/// rather than registering two identical actions: in the Shortcuts
/// app they would sit side by side doing the same thing.
nonisolated struct VentureMapShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: LogOutreachIntent(),
            phrases: [
                "Log outreach in \(.applicationName)",
                "Add an event in \(.applicationName)",
                "Log an event in \(.applicationName)"
            ],
            shortTitle: "Log Outreach",
            systemImageName: "plus.circle"
        )
        AppShortcut(
            intent: ReachSummaryIntent(),
            phrases: [
                "Show my reach in \(.applicationName)",
                "Check my reach in \(.applicationName)"
            ],
            shortTitle: "My Reach",
            systemImageName: "chart.bar"
        )
        AppShortcut(
            intent: OpenReachIntent(),
            phrases: [
                "Open my reach in \(.applicationName)"
            ],
            shortTitle: "Open My Reach",
            systemImageName: "chart.bar"
        )
    }
}
