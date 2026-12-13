import Foundation
import CoreLocation

/// Portable, user-owned backup of everything Venture Map keeps locally:
/// the profile fields, organizations, and logged events. Exported as a
/// JSON file the person can save to Files or iCloud Drive and import
/// back on any device. There is no Venture Map server or cloud account,
/// so this file is the backup, and the app says so plainly.
struct VentureMapBackup: Codable, Equatable {
    static let currentVersion = 1

    var version: Int = currentVersion
    var exportedAt: Date = .now
    var organizationName: String
    var email: String
    var location: String
    var outreachFocus: String
    var organizations: [Business]
    var selectedOrganizationID: UUID?
    var events: [BackupEvent]

    struct BackupEvent: Codable, Equatable, Identifiable {
        var id: UUID
        var name: String
        var organizationID: UUID
        var neighborhood: String
        var location: String
        var peopleReached: Int
        var category: EventCategory
        var eventType: EventType
        var date: Date
        var latitude: Double
        var longitude: Double
        var pointOfContact: String
        var phoneNumber: String
        var email: String

        @MainActor
        init(event: CommunityEvent) {
            id = event.id
            name = event.name
            organizationID = event.businessID
            neighborhood = event.neighborhood
            location = event.location
            peopleReached = event.peopleReached
            category = event.category
            eventType = event.eventType
            date = event.date
            latitude = event.latitude
            longitude = event.longitude
            pointOfContact = event.pointOfContact
            phoneNumber = event.phoneNumber
            email = event.email
        }

        @MainActor
        func makeEvent() -> CommunityEvent {
            CommunityEvent(
                id: id,
                name: name,
                businessID: organizationID,
                neighborhood: neighborhood,
                location: location,
                peopleReached: peopleReached,
                category: category,
                eventType: eventType,
                date: date,
                coordinate: .init(latitude: latitude, longitude: longitude),
                pointOfContact: pointOfContact,
                phoneNumber: phoneNumber,
                email: email
            )
        }
    }

    enum BackupError: LocalizedError {
        case unsupportedVersion(Int)
        case notABackup

        var errorDescription: String? {
            switch self {
            case .unsupportedVersion(let version):
                "This backup was made by a newer version of Venture Map (format \(version)). Update the app, then import again."
            case .notABackup:
                "That file is not a Venture Map backup."
            }
        }
    }

    func encoded() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return try encoder.encode(self)
    }

    static func decode(from data: Data) throws -> VentureMapBackup {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        guard let backup = try? decoder.decode(VentureMapBackup.self, from: data) else {
            throw BackupError.notABackup
        }
        guard backup.version <= currentVersion else {
            throw BackupError.unsupportedVersion(backup.version)
        }
        return backup
    }

    /// A dated file name so repeated exports in Files stay tellable apart.
    var suggestedFileName: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return "VentureMap-Backup-\(formatter.string(from: exportedAt)).json"
    }
}
