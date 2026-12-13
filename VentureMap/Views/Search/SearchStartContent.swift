import SwiftUI

/// What `LocationSearchView` shows before the user types anything: a short
/// "recent searches" style list built from the first few events.
struct SearchStartContent: View {
    let events: [CommunityEvent]
    var scopeDescription = "All time"
    let onSelectEvent: (CommunityEvent) -> Void

    var body: some View {
        List {
            Section {
                ForEach(events.prefix(3)) { event in
                    Button {
                        onSelectEvent(event)
                    } label: {
                        Label(event.location, systemImage: "mappin.circle")
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .foregroundStyle(.primary)
                    .frame(minHeight: 44)
                }
            } header: {
                Text("Your places")
            } footer: {
                Text(scopeDescription)
            }
        }
        .listStyle(.insetGrouped)
    }
}
