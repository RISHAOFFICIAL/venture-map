import SwiftUI

/// In-app privacy and terms text, accurate to how Venture Map actually
/// works today: a local profile on this device, no server account, no
/// tracking, no data leaves the phone unless the person exports a backup
/// or opens a support link themselves.
enum LegalDocument: String, Identifiable {
    case privacy
    case terms

    var id: String { rawValue }

    var title: String {
        switch self {
        case .privacy: "Privacy"
        case .terms: "Terms of Use"
        }
    }

    var body: String {
        switch self {
        case .privacy:
            """
            Venture Map keeps your profile, organizations, and events on this device. There is no Venture Map account and no server that receives your data.

            What is stored on this device: your organization name, optional email label, location, outreach focus, organizations, and the events you log, including place names, dates, people reached, and any contact details you add.

            Location: if you allow it, your location is used only to center the map on where you are. It is not stored or sent anywhere by Venture Map.

            Backups: exporting creates a JSON file you control. Save it somewhere safe, because anyone with that file can read it. Importing replaces the profile data on this device with the backup's contents.

            Deleting: Profile, Delete Profile permanently removes your profile, organizations, and saved events from this device.

            Support: if you contact Lexis Sapphire Studio through the support link or email, that message is handled under the studio's normal business practices.
            """
        case .terms:
            """
            Venture Map is a local outreach tracking tool provided by Lexis Sapphire Studio.

            Your data is yours. It stays on your device unless you export or share it. Because there is no cloud account, Lexis Sapphire Studio cannot recover data from a lost or reset device. Export backups regularly if your history matters.

            You are responsible for the accuracy of what you log and for having permission to store contact details for other people.

            The app is provided as is, without warranty. Features may change as the app improves.
            """
        }
    }
}

struct LegalDocumentView: View {
    @Environment(\.dismiss) private var dismiss
    let document: LegalDocument

    var body: some View {
        NavigationStack {
            ScrollView {
                Text(document.body)
                    .font(.body)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
                    .textSelection(.enabled)
            }
            .navigationTitle(document.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .frame(minHeight: 44)
                }
            }
        }
    }
}

/// Support, privacy, and terms rows shared by the signed-in profile and
/// the guest profile. Support goes to the studio's verified intake page.
struct LegalAndSupportSection: View {
    @State private var document: LegalDocument?

    var body: some View {
        Section {
            Link(destination: URL(string: "https://lexissapphirestudio.com/intake/")!) {
                Label("Contact support", systemImage: "questionmark.circle")
                    .frame(minHeight: 44)
            }
            Button {
                document = .privacy
            } label: {
                Label("Privacy", systemImage: "hand.raised")
                    .frame(minHeight: 44)
            }
            Button {
                document = .terms
            } label: {
                Label("Terms of Use", systemImage: "doc.text")
                    .frame(minHeight: 44)
            }
        } header: {
            Text("Support and legal")
        } footer: {
            Text("Venture Map by Lexis Sapphire Studio. Your data stays on this device unless you export it.")
        }
        .sheet(item: $document) { document in
            LegalDocumentView(document: document)
        }
    }
}
