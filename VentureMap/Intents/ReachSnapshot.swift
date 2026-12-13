import Foundation

/// A tiny, read-only copy of the Reach tab's totals, kept in
/// UserDefaults so the Reach summary intent can answer without
/// opening the app.
///
/// Why a snapshot instead of the intent reading SwiftData itself?
/// Opening a second `ModelContainer(for: CommunityEvent.self)` from
/// `perform()` would duplicate the store setup `MyApp` owns, and two
/// containers over one store is exactly the kind of thing that works
/// until it quietly doesn't. The snapshot is the safer trade: the
/// home view republishes it whenever the signed-in events change
/// (add, edit, delete, import, first-launch seeding all flow through
/// the same `@Query`), so it is current as of the last in-app change —
/// and events can only change in the app.
///
/// What the snapshot deliberately is not:
/// - Not guest data. Practice events never publish, so Siri can never
///   read practice numbers back as if they were real.
/// - Not kept across sign-out. `LocalProfileStore` clears it, so a
///   signed-out phone has no totals to read aloud.
/// - Not filtered. It matches the Reach tab (all of the profile's
///   events), not the map card's business/time filters.
nonisolated struct ReachSnapshot: Codable, Equatable, Sendable {
    var totalPeople: Int
    var eventCount: Int
    var neighborhoodCount: Int
    /// The highest-reach location, ranked the same way the Reach tab
    /// ranks "Top spots" (people reached, then event count). Nil when
    /// there are no events yet.
    var topLocation: String?

    /// What Siri says for this snapshot. Kept here, next to the data,
    /// so the wording is unit-testable without running an intent.
    var dialogText: String {
        guard eventCount > 0 else {
            return "No events logged yet in Venture Map. "
                + "Log your first event and your reach will start building here."
        }
        let people = totalPeople == 1 ? "1 person" : "\(totalPeople.formatted()) people"
        let events = eventCount == 1 ? "1 event" : "\(eventCount.formatted()) events"
        let neighborhoods = neighborhoodCount == 1
            ? "1 neighborhood"
            : "\(neighborhoodCount.formatted()) neighborhoods"
        var text = "You've reached \(people) across \(events) in \(neighborhoods)."
        if let topLocation, !topLocation.isEmpty {
            text += " Your top spot is \(topLocation)."
        }
        return text
    }

    /// What Siri says when there is no snapshot: never signed in on
    /// this phone, signed out since, or the Reach tab has not been
    /// seen since this feature shipped. It says how to fix that
    /// instead of inventing a zero.
    static let noSnapshotDialogText =
        "I don't have a reach summary yet. Open Venture Map, sign in, "
        + "and take a look at your Reach tab once, then ask me again."
}

/// Saves and loads the `ReachSnapshot` as JSON in UserDefaults, the
/// same shape `BusinessStore` uses for the businesses list.
/// `nonisolated` for the same reason as `PendingAppActionStore`: the
/// intent reads it off the main actor.
nonisolated enum ReachSnapshotStore {
    static let snapshotKey = "venturemap.reachSnapshot"

    static func save(_ snapshot: ReachSnapshot, defaults: UserDefaults = .standard) {
        if let data = try? JSONEncoder().encode(snapshot) {
            defaults.set(data, forKey: snapshotKey)
        }
    }

    static func load(defaults: UserDefaults = .standard) -> ReachSnapshot? {
        guard let data = defaults.data(forKey: snapshotKey) else { return nil }
        return try? JSONDecoder().decode(ReachSnapshot.self, from: data)
    }

    static func clear(defaults: UserDefaults = .standard) {
        defaults.removeObject(forKey: snapshotKey)
    }
}
