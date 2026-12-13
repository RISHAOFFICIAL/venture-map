import Foundation

/// Count-plus-noun wording ("1 event", "2 events", "1 person") in one
/// place, so visible text and VoiceOver labels can never disagree about
/// pluralization again. Dec 13 simulator verification found "1 events"
/// spoken and shown across the Reach tab because each view built its
/// own string; every count phrase now goes through here.
///
/// Only the singular/plural choice lives here. Callers still own the
/// surrounding sentence ("across \(CountText.neighborhoods(3))").
enum CountText {
    static func events(_ count: Int) -> String {
        "\(count.formatted()) \(count == 1 ? "event" : "events")"
    }

    static func neighborhoods(_ count: Int) -> String {
        "\(count.formatted()) \(count == 1 ? "neighborhood" : "neighborhoods")"
    }

    /// "1 person" / "2 people" — the noun changes, not just an "s".
    static func people(_ count: Int) -> String {
        "\(count.formatted()) \(count == 1 ? "person" : "people")"
    }

    static func places(_ count: Int) -> String {
        "\(count.formatted()) \(count == 1 ? "place" : "places")"
    }
}
