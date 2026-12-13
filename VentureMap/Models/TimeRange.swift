import SwiftUI

/// A selectable date filter ("30 days", "90 days", "This year",
/// "All time") used by `EventFilters` to narrow down which events
/// show on the map.
enum TimeRange: CaseIterable, Identifiable {
    case thirtyDays
    case ninetyDays
    case thisYear
    case allTime

    // `Self` here means "whatever type this is" — i.e. `TimeRange`. Using an
    // enum case as its own `id` is a common shortcut when the cases
    // themselves are already unique and `Equatable`.
    var id: Self { self }

    var title: String {
        switch self {
        case .thirtyDays: "30 days"
        case .ninetyDays: "90 days"
        case .thisYear: "This year"
        case .allTime: "All time"
        }
    }

    /// How this range reads in a scope line ("Last 90 days"), where
    /// the bare chip title ("90 days") would not say what the totals
    /// next to it cover.
    var scopeTitle: String {
        switch self {
        case .thirtyDays: "Last 30 days"
        case .ninetyDays: "Last 90 days"
        case .thisYear: "This year"
        case .allTime: "All time"
        }
    }

    /// Checks whether a given date falls inside this range, counting
    /// backwards from right now. This is a regular **method** (a function
    /// that belongs to the type), not a computed property, because it needs
    /// an input (`date`) to produce an answer.
    func includes(_ date: Date) -> Bool {
        includes(date, now: .now)
    }

    /// `includes(_:)` with the reference date passed in, so the scope
    /// logic can be unit-tested against fixed dates instead of
    /// whenever the test happens to run.
    ///
    /// `.allTime` exists because "This year" used to be the widest
    /// range: an event from last year could never appear on the map,
    /// and "Clear Filters" (which widened to "This year") could not
    /// bring it back.
    func includes(_ date: Date, now: Date) -> Bool {
        let calendar = Calendar.current

        switch self {
        case .thirtyDays:
            return date >= calendar.date(byAdding: .day, value: -30, to: now) ?? .distantPast
        case .ninetyDays:
            return date >= calendar.date(byAdding: .day, value: -90, to: now) ?? .distantPast
        case .thisYear:
            return date >= calendar.dateInterval(of: .year, for: now)?.start ?? .distantPast
        case .allTime:
            return true
        }
    }
}
