import SwiftUI

/// A label paired with an arbitrary editable control (a `TextField`, a
/// `Picker`, a `DatePicker`...), used throughout `EventInformation`'s editing
/// mode.
///
/// Like `AuthenticationForm`, this is **generic** (`<Content: View>`) and
/// uses `@ViewBuilder` — it doesn't know or care whether `content` is a
/// `TextField` or a `Picker`, only that it's *some* `View`. This lets one row
/// layout be reused for every field type in the edit form.
struct EditDetailRow<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(.caption.weight(.semibold))
                content
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(minHeight: 44)
        } else {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Text(title)
                    .font(.caption.weight(.semibold))
                    .frame(minWidth: 112, alignment: .leading)
                content
                    .multilineTextAlignment(.trailing)
            }
            .frame(minHeight: 44)
        }
    }
}
