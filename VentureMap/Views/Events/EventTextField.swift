import SwiftUI

/// A `TextField` preconfigured with sensible keyboard/capitalization
/// defaults, so `AddEventView`'s form doesn't repeat the same three
/// modifiers on every field.
struct EventTextField: View {
    let title: String
    @Binding var text: String
    var keyboardType: UIKeyboardType = .default
    var textContentType: UITextContentType? = nil

    var body: some View {
        TextField(title, text: $text)
            .keyboardType(keyboardType)
            .textContentType(textContentType)
            .frame(minHeight: 44)
            .textInputAutocapitalization(keyboardType == .emailAddress ? .never : .words)
            .submitLabel(.next)
    }
}
