import SwiftUI
import UniformTypeIdentifiers

/// The profile sheet: account/organization settings and the list of
/// businesses, or (for guests) a sign-in prompt instead.
///
/// - **`@Binding var businesses: [Business]`**: this view edits the parent's
///   array of businesses directly through the binding. `ForEach($businesses)
///   { $business in ... }` is a neat trick worth noticing: binding to a
///   collection and then re-binding each element (`$business`) inside the
///   loop lets every row's `TextField` edit that one business in place.
/// - **`isEditingBusinesses`** is a plain `@State` flag that swaps each
///   business row between read-only `Text` and editable `TextField`s, so
///   nothing can be changed until "Edit" is pressed.
/// - Notice the top-level `if allowsSaving { ... } else { ... }` inside
///   `body` — an entire `Form` versus an entire `GuestProfilePrompt`,
///   chosen once per redraw depending on whether this is a guest session.
struct ProfileView: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var accountName: String
    @Binding var organizationFocus: String
    @Binding var businesses: [Business]
    // Nil when the account has no business yet (sample data off, user
    // hasn't added one).
    @Binding var selectedBusinessID: UUID?
    let allowsSaving: Bool
    let onRequireSignIn: () -> Void
    let onRequireSignUp: () -> Void
    let onSelectGuestFeature: (GuestFeature) -> Void
    /// Replays the guided tour (signed-in accounts). The profile dismisses
    /// itself first, so the tour plays over the map, not under this sheet.
    let onReplayTour: () -> Void
    /// Ends the local session and returns to splash, keeping profile data.
    let onSignOut: () -> Void
    /// Permanently deletes the local profile and all of its saved data.
    let onDeleteProfile: () -> Void
    var showsCloseButton = true
    var onAddEvent: (() -> Void)? = nil
    /// Builds a portable backup of the local profile for export.
    var onMakeBackup: (() -> VentureMapBackup)? = nil
    /// Replaces local profile data with an imported backup.
    var onImportBackup: ((VentureMapBackup) -> Void)? = nil
    // Details captured at sign in / sign up (see `SignInView`, `SignUpView`).
    @AppStorage("accountEmail") private var accountEmail = ""
    @AppStorage("accountLocation") private var accountLocation = ""
    // Account and business rows are read-only until "Edit" is pressed.
    @State private var isEditingAccount = false
    @State private var isEditingBusinesses = false
    @State private var showsSignOutConfirmation = false
    @State private var showsDeleteProfileConfirmation = false
    @State private var exportURL: URL?
    @State private var showsImporter = false
    @State private var pendingImport: VentureMapBackup?
    @State private var backupMessage: String?
    @State private var businessToDelete: Business?

    /// One label/value line in the Account section: plain text normally, an
    /// editable `TextField` while the section is being edited.
    @ViewBuilder
    private func accountRow(_ title: String, text: Binding<String>, placeholder: String) -> some View {
        LabeledContent(title) {
            if isEditingAccount {
                TextField(placeholder, text: text)
                    .multilineTextAlignment(.trailing)
            } else {
                Text(text.wrappedValue.isEmpty ? "—" : text.wrappedValue)
            }
        }
    }

    /// Removes a business, always keeping at least one, and re-selects
    /// another if the active one was deleted.
    private func deleteBusiness(_ business: Business) {
        guard businesses.count > 1 else { return }
        businesses.removeAll { $0.id == business.id }
        if !businesses.contains(where: { $0.id == selectedBusinessID }) {
            selectedBusinessID = businesses[0].id
        }
    }

    private func makeExportFile() {
        guard let backup = onMakeBackup?() else {
            backupMessage = "Backup is not available in guest mode."
            return
        }
        do {
            let url = FileManager.default.temporaryDirectory
                .appendingPathComponent(backup.suggestedFileName)
            try backup.encoded().write(to: url, options: .atomic)
            exportURL = url
            backupMessage = "Backup ready. Tap Share or save backup file and put it somewhere safe."
        } catch {
            backupMessage = "The backup file could not be created."
        }
    }

    var body: some View {
        NavigationStack {
            if allowsSaving {
                Form {
                    Section {
                        // Read-only text until Edit is pressed, then fields.
                        accountRow("Organization", text: $accountName, placeholder: "Organization name")
                        if isEditingAccount || !accountEmail.isEmpty {
                            accountRow("Email", text: $accountEmail, placeholder: "Email")
                        }
                        if isEditingAccount || !accountLocation.isEmpty {
                            accountRow("Location", text: $accountLocation, placeholder: "City, State")
                        }
                        accountRow("Outreach focus", text: $organizationFocus, placeholder: "What your organization focuses on")
                    } header: {
                        HStack {
                            Text("Local profile")
                            Spacer()
                            Button(isEditingAccount ? "Confirm" : "Edit") {
                                withAnimation { isEditingAccount.toggle() }
                            }
                            .fontWeight(isEditingAccount ? .semibold : .regular)
                            .textCase(nil)
                        }
                    }

                    Section {
                        ForEach($businesses) { $business in
                            HStack(spacing: 12) {
                                if isEditingBusinesses {
                                    Button {
                                        businessToDelete = business
                                    } label: {
                                        Image(systemName: "minus.circle.fill")
                                            .foregroundStyle(.red)
                                            .frame(width: 44, height: 44)
                                    }
                                    .buttonStyle(.plain)
                                    .disabled(businesses.count <= 1)
                                    .accessibilityLabel("Delete \(business.name)")
                                }

                                // Plain text until Edit is pressed, so rows
                                // can't be changed by accident.
                                VStack(alignment: .leading) {
                                    if isEditingBusinesses {
                                        TextField("Organization name", text: $business.name)
                                        TextField("Organization location", text: $business.location)
                                            .font(.caption)
                                    } else {
                                        Text(business.name)
                                        Text(business.location)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                Spacer()
                                if selectedBusinessID == business.id && !isEditingBusinesses {
                                    Image(systemName: "checkmark")
                                        .foregroundStyle(Color.ventureGreen)
                                        .accessibilityHidden(true)
                                }
                            }
                            .frame(minHeight: 44)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                if !isEditingBusinesses {
                                    selectedBusinessID = business.id
                                }
                            }
                            .accessibilityElement(children: .combine)
                            .accessibilityLabel("\(business.name), \(business.location)\(selectedBusinessID == business.id ? ", selected organization" : "")")
                            .accessibilityHint(isEditingBusinesses ? "" : "Double tap to select this organization")
                            .accessibilityAddTraits(selectedBusinessID == business.id ? [.isButton, .isSelected] : .isButton)
                        }

                        if businesses.isEmpty {
                            // No business yet: offer the first one right
                            // here, without hiding it behind Edit. Editing
                            // turns on so the name and location fields are
                            // ready to fill in immediately.
                            Button {
                                let business = Business(name: "New organization", location: "Detroit, MI")
                                businesses.append(business)
                                selectedBusinessID = business.id
                                isEditingBusinesses = true
                            } label: {
                                Label("Add your organization", systemImage: "plus.circle.fill")
                                .frame(minHeight: 44)
                            }
                        }

                        if isEditingBusinesses && !businesses.isEmpty {
                            Button {
                                let business = Business(name: "New organization", location: "Detroit, MI")
                                businesses.append(business)
                                selectedBusinessID = business.id
                            } label: {
                                Label("Add another organization", systemImage: "plus.circle.fill")
                                .frame(minHeight: 44)
                            }
                        }
                    } header: {
                        // The Edit/Confirm button lives here so it only
                        // applies to the businesses list.
                        HStack {
                            Text("Organizations")
                            Spacer()
                            Button(isEditingBusinesses ? "Confirm" : "Edit") {
                                withAnimation { isEditingBusinesses.toggle() }
                            }
                            .fontWeight(isEditingBusinesses ? .semibold : .regular)
                            .textCase(nil)
                        }
                    }

                    Section {
                        Button {
                            makeExportFile()
                        } label: {
                            Label("Export backup", systemImage: "square.and.arrow.up")
                                .frame(minHeight: 44)
                        }
                        if let exportURL {
                            ShareLink(item: exportURL) {
                                Label("Share or save backup file", systemImage: "doc.badge.arrow.up")
                                    .frame(minHeight: 44)
                            }
                        }
                        Button {
                            showsImporter = true
                        } label: {
                            Label("Import backup", systemImage: "square.and.arrow.down")
                                .frame(minHeight: 44)
                        }
                        if let backupMessage {
                            Text(backupMessage)
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                    } header: {
                        Text("Your data")
                    } footer: {
                        Text("There is no cloud account. Export a backup file and save it in Files or iCloud Drive to protect your history or move it to another device. Importing replaces the profile data on this device.")
                    }

                    LegalAndSupportSection()

                    Section {
                        Button {
                            dismiss()
                            onReplayTour()
                        } label: {
                            Label("Practice your first log", systemImage: "play.circle.fill")
                                .frame(minHeight: 44)
                        }
                    }

                    Section {
                        Button(role: .destructive) {
                            showsSignOutConfirmation = true
                        } label: {
                            Label("Close Profile", systemImage: "rectangle.portrait.and.arrow.right")
                                .frame(minHeight: 44)
                        }

                        Button(role: .destructive) {
                            showsDeleteProfileConfirmation = true
                        } label: {
                            Label("Delete Profile", systemImage: "trash")
                                .frame(minHeight: 44)
                        }
                    } footer: {
                        Text("Closing your profile keeps it, your organizations, and your events on this device. Deleting your profile permanently removes them.")
                    }
                }
                .confirmationDialog(
                    "Delete this organization?",
                    isPresented: Binding(
                        get: { businessToDelete != nil },
                        set: { if !$0 { businessToDelete = nil } }
                    ),
                    titleVisibility: .visible
                ) {
                    Button("Delete Organization", role: .destructive) {
                        if let businessToDelete { deleteBusiness(businessToDelete) }
                        businessToDelete = nil
                    }
                    Button("Cancel", role: .cancel) { businessToDelete = nil }
                } message: {
                    Text("Events logged under \(businessToDelete?.name ?? "this organization") will stay saved but will not show until an organization with the same record exists. Export a backup first if unsure.")
                }
                .confirmationDialog(
                    "Close your profile?",
                    isPresented: $showsSignOutConfirmation,
                    titleVisibility: .visible
                ) {
                    Button("Close Profile", role: .destructive) {
                        dismiss()
                        onSignOut()
                    }
                    Button("Cancel", role: .cancel) {}
                } message: {
                    Text("Your profile, organizations, and events will stay saved on this device.")
                }
                .confirmationDialog(
                    "Delete your profile?",
                    isPresented: $showsDeleteProfileConfirmation,
                    titleVisibility: .visible
                ) {
                    Button("Delete Profile", role: .destructive) {
                        dismiss()
                        onDeleteProfile()
                    }
                    Button("Cancel", role: .cancel) {}
                } message: {
                    Text("This permanently deletes your profile, organizations, and saved events from this device. This cannot be undone.")
                }
                .fileImporter(isPresented: $showsImporter, allowedContentTypes: [.json]) { result in
                    switch result {
                    case .success(let url):
                        let scoped = url.startAccessingSecurityScopedResource()
                        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                        do {
                            let data = try Data(contentsOf: url)
                            pendingImport = try VentureMapBackup.decode(from: data)
                        } catch {
                            backupMessage = (error as? LocalizedError)?.errorDescription ?? "That file could not be imported."
                        }
                    case .failure:
                        backupMessage = "Import was cancelled or the file could not be opened."
                    }
                }
                .confirmationDialog(
                    "Replace data on this device?",
                    isPresented: Binding(
                        get: { pendingImport != nil },
                        set: { if !$0 { pendingImport = nil } }
                    ),
                    titleVisibility: .visible
                ) {
                    Button("Import and Replace", role: .destructive) {
                        if let pendingImport {
                            onImportBackup?(pendingImport)
                            backupMessage = "Backup imported. Your profile, organizations, and events now match the backup file."
                        }
                        pendingImport = nil
                    }
                    Button("Cancel", role: .cancel) { pendingImport = nil }
                } message: {
                    Text("Importing replaces your current profile, organizations, and saved events with the backup. Export first if you want to keep what is here now.")
                }
                .navigationTitle("Profile")
                .toolbar {
                    if showsCloseButton {
                        ToolbarItem(placement: .confirmationAction) {
                            Button {
                                dismiss()
                            } label: {
                                Image(systemName: "checkmark")
                                    .frame(width: 44, height: 44)
                            }
                            .accessibilityLabel("Confirm profile changes")
                        }
                    }
                    if let onAddEvent {
                        ToolbarItem(placement: .primaryAction) {
                            Button(action: onAddEvent) {
                                Image(systemName: "plus")
                                    .frame(width: 44, height: 44)
                            }
                            .accessibilityLabel("Add event")
                        }
                    }
                }
            } else {
                GuestProfilePrompt(
                    onSelectFeature: { feature in
                        dismiss()
                        onSelectGuestFeature(feature)
                    },
                    onSignIn: {
                        dismiss()
                        onRequireSignIn()
                    },
                    onSignUp: {
                        dismiss()
                        onRequireSignUp()
                    }
                )
                .navigationTitle("Profile")
                .toolbar {
                    if showsCloseButton {
                        ToolbarItem(placement: .cancellationAction) {
                            Button {
                                dismiss()
                            } label: {
                                Image(systemName: "xmark")
                                    .frame(width: 44, height: 44)
                            }
                            .accessibilityLabel("Close")
                        }
                    }
                    if let onAddEvent {
                        ToolbarItem(placement: .primaryAction) {
                            Button(action: onAddEvent) {
                                Image(systemName: "plus")
                                    .frame(width: 44, height: 44)
                            }
                            .accessibilityLabel("Add event")
                        }
                    }
                }
            }
        }
    }
}
