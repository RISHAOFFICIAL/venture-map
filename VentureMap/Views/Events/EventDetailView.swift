import SwiftUI

/// The sheet shown when tapping an event — displays `EventInformation` in
/// read-only mode, with a pencil button that flips it into editing mode and
/// then saves/commits the change.
///
/// `@State private var event: CommunityEvent`, initialized from
/// `event.detachedCopy()`, is a **local, editable copy** that is not
/// attached to the SwiftData store. Nothing written here changes the saved
/// event back in `VentureMapHomeView` until `onSave` is explicitly called —
/// this is what lets someone open the edit form, make changes, and still
/// cancel out (by dismissing) without those changes ever taking effect.
struct EventDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var event: CommunityEvent
    @State private var isEditing = false
    let onSave: (CommunityEvent) -> Void

    init(event: CommunityEvent, onSave: @escaping (CommunityEvent) -> Void) {
        _event = State(initialValue: event.detachedCopy())
        self.onSave = onSave
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    EventInformation(event: $event, isEditing: isEditing)
                }

                if !isEditing {
                    Section {
                        Label("Tap the pencil to edit this event.", systemImage: "pencil")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle(event.location)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(isEditing ? "Cancel" : "Close") {
                        if isEditing {
                            isEditing = false
                        } else {
                            dismiss()
                        }
                    }
                    .frame(minHeight: 44)
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        if isEditing {
                            event.category = event.eventType.category
                            onSave(event)
                            isEditing = false
                        } else {
                            isEditing = true
                        }
                    } label: {
                        Text(isEditing ? "Save" : "Edit")
                            .fontWeight(.semibold)
                            .frame(minHeight: 44)
                    }
                }
            }
        }
    }
}
