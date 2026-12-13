import SwiftUI

/// The "create an account" screen — essentially the same shell as
/// `SignInView` (both use `AuthenticationForm`), but with a different set of
/// fields and no "saved account" shortcut, since there's nothing saved yet.
struct SignUpView: View {
    @State private var organizationName = ""
    @State private var email = ""
    @State private var primaryLocation = ""
    // The signed-in account's details, shown later in `ProfileView`.
    @AppStorage("accountOrganization") private var accountOrganization = ""
    @AppStorage("accountEmail") private var accountEmail = ""
    @AppStorage("accountLocation") private var accountLocation = ""

    let onCancel: () -> Void
    let onComplete: () -> Void

    var body: some View {
        AuthenticationForm(
            title: "Create your profile",
            subtitle: "Your profile lives on this device only. No password, no server account. Export a backup from Profile to keep a copy.",
            primaryActionTitle: "Create profile",
            onCancel: onCancel,
            onComplete: {
                accountOrganization = organizationName.trimmingCharacters(in: .whitespacesAndNewlines)
                accountEmail = email
                accountLocation = primaryLocation.trimmingCharacters(in: .whitespacesAndNewlines)
                onComplete()
            },
            isPrimaryEnabled: !organizationName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
            validationMessage: organizationName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Enter your organization name to continue." : nil
        ) {
            TextField("Organization name", text: $organizationName)
                .textInputAutocapitalization(.words)
                .textContentType(.organizationName)
                .frame(minHeight: 44)
            TextField("Primary location", text: $primaryLocation)
                .textInputAutocapitalization(.words)
                .textContentType(.addressCityAndState)
                .frame(minHeight: 44)
            TextField("Email", text: $email)
                .textInputAutocapitalization(.never)
                .keyboardType(.emailAddress)
                .textContentType(.emailAddress)
                .frame(minHeight: 44)
            Text("Organization name is required. Email is optional and only labels your profile.")
                .font(.footnote)
                .foregroundStyle(.white.opacity(0.85))
        }
    }
}
