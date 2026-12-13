import SwiftUI
import MapKit

/// The "log a new event" form, presented as a sheet from the home screen's
/// `+` button.
///
/// This is one of the more advanced views in the app — a good one to study
/// once the simpler views make sense. Highlights:
///
/// - **`.onChange(of:)`**: several fields "sanitize themselves" as you type
///   — e.g. `phoneNumber` strips non-digits and caps the length at 10,
///   `email` strips whitespace. Each `.onChange` runs right after the bound
///   value changes, letting the view immediately correct it.
/// - **`.task(id: location)`**: unlike a plain `.task { }` (which runs once
///   when the view appears), `.task(id:)` re-runs its body *every time* the
///   `id` value changes — here, every time `location` changes, it restarts
///   `updateAddressSuggestions()` and cancels any search already in flight.
/// - **Debouncing**: `try? await Task.sleep(for: .milliseconds(300))`
///   followed by `guard !Task.isCancelled else { return }` is how this view
///   avoids firing a network search on every single keystroke — it waits
///   300ms after the last change, and bails out early if the user typed
///   again (and `.task(id:)` cancelled this one) before that time was up.
/// - **`isReadyToSave`**: a computed property combining several checks
///   (non-empty name, valid phone length, `@` in the email, date not in the
///   future) into one `Bool`, used to `.disabled(...)` the save button.
struct AddEventView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var eventName = ""
    @State private var location: String
    @State private var selectedEventType: EventType = .communityEvent
    @State private var date = Date()
    @State private var peopleReached = ""
    @State private var pointOfContact = ""
    @State private var phoneNumber = ""
    @State private var email = ""
    @State private var addressSuggestions: [AddressLookupResult] = []
    @State private var selectedCoordinate: CLLocationCoordinate2D?
    @State private var resolvedLocationName = ""
    @State private var didCompleteGuided = false

    let businessID: UUID
    let allowsSaving: Bool
    /// Guided first Log outreach: checklist on top, guest completes a
    /// practice event, success screen instead of a silent dismiss.
    let isGuidedFirstLog: Bool
    let onGuidedSkip: () -> Void
    let onGuidedComplete: () -> Void
    let onRequireSignIn: () -> Void
    let onSave: (CommunityEvent) -> Void

    init(
        initialLocation: String,
        businessID: UUID,
        allowsSaving: Bool,
        isGuidedFirstLog: Bool = false,
        onGuidedSkip: @escaping () -> Void = {},
        onGuidedComplete: @escaping () -> Void = {},
        onRequireSignIn: @escaping () -> Void,
        onSave: @escaping (CommunityEvent) -> Void
    ) {
        _location = State(initialValue: initialLocation)
        self.businessID = businessID
        self.allowsSaving = allowsSaving
        self.isGuidedFirstLog = isGuidedFirstLog
        self.onGuidedSkip = onGuidedSkip
        self.onGuidedComplete = onGuidedComplete
        self.onRequireSignIn = onRequireSignIn
        self.onSave = onSave
    }

    var body: some View {
        NavigationStack {
            Group {
            if didCompleteGuided {
                guidedSuccess
            } else {
            Form {
                if isGuidedFirstLog {
                    guidedChecklistSection
                }
                Section {
                    Label("Fields marked * are required. Phone and email are optional.", systemImage: "info.circle")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                if !isGuidedFirstLog && allowsSaving && !validationMessages.isEmpty {
                    Section("Before you save") {
                        ForEach(validationMessages, id: \.self) { message in
                            Label(message, systemImage: "exclamationmark.circle")
                                .font(.callout)
                                .foregroundStyle(.orange)
                        }
                    }
                }

                Section {
                    EventTextField(title: "Event name *", text: $eventName)
                        .onChange(of: eventName) { _, newValue in
                            eventName = nameCharacters(in: newValue)
                        }
                    EventTextField(title: "Location *", text: $location, textContentType: .fullStreetAddress)
                        .onChange(of: location) { _, newValue in
                            if newValue != resolvedLocationName {
                                selectedCoordinate = nil
                            }
                        }

                    if !addressSuggestions.isEmpty {
                        Section("Map suggestions") {
                            ForEach(addressSuggestions) { suggestion in
                                Button {
                                    resolvedLocationName = suggestion.name
                                    location = suggestion.name
                                    selectedCoordinate = suggestion.coordinate
                                    addressSuggestions = []
                                } label: {
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(suggestion.name)
                                            .foregroundStyle(.primary)
                                        Text(suggestion.address)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                            }
                        }
                    }

                    Picker("Event Type", selection: $selectedEventType) {
                        ForEach(EventType.allCases) { type in
                            Text(type.title).tag(type)
                        }
                    }
                    DatePicker("Date/Time *", selection: $date, in: ...Date.now)
                    EventTextField(title: isGuidedFirstLog ? "People reached *" : "People reached (optional)", text: $peopleReached, keyboardType: .numberPad)
                        .onChange(of: peopleReached) { _, newValue in
                            peopleReached = String(newValue.filter(\.isNumber))
                        }
                    EventTextField(title: "Point of contact *", text: $pointOfContact, textContentType: .name)
                        .onChange(of: pointOfContact) { _, newValue in
                            pointOfContact = nameCharacters(in: newValue)
                        }
                    EventTextField(title: "Phone number (optional)", text: $phoneNumber, keyboardType: .phonePad, textContentType: .telephoneNumber)
                        .onChange(of: phoneNumber) { _, newValue in
                            phoneNumber = String(newValue.filter(\.isNumber).prefix(10))
                        }
                    EventTextField(title: "Email (optional)", text: $email, keyboardType: .emailAddress, textContentType: .emailAddress)
                        .onChange(of: email) { _, newValue in
                            email = newValue.filter { !$0.isWhitespace }
                        }
                }
            }
            }
            }
            .navigationTitle(isGuidedFirstLog ? "Log your first outreach" : "Add Event")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(isGuidedFirstLog ? "Skip for now" : "Cancel") {
                        if isGuidedFirstLog { onGuidedSkip() }
                        dismiss()
                    }
                        .frame(minHeight: 44)
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        guard allowsSaving || isGuidedFirstLog else {
                            dismiss()
                            onRequireSignIn()
                            return
                        }

                        let place = location.trimmingCharacters(in: .whitespacesAndNewlines)
                        onSave(
                            CommunityEvent(
                                name: eventName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? selectedEventType.title : eventName,
                                businessID: businessID,
                                neighborhood: place.isEmpty ? "New location" : place,
                                location: place.isEmpty ? "Location to refine" : place,
                                peopleReached: Int(peopleReached) ?? 0,
                                category: selectedEventType.category,
                                eventType: selectedEventType,
                                date: date,
                                coordinate: selectedCoordinate ?? CommunityEvent.nextCoordinate,
                                pointOfContact: pointOfContact,
                                phoneNumber: phoneNumber,
                                email: email
                            )
                        )
                        if isGuidedFirstLog {
                            onGuidedComplete()
                            didCompleteGuided = true
                        } else {
                            dismiss()
                        }
                    } label: {
                        Text(isGuidedFirstLog
                            ? (allowsSaving ? "Save my first event" : "Finish practice event")
                            : (allowsSaving ? "Save" : "Create profile to save"))
                            .fontWeight(.semibold)
                            .frame(minHeight: 44)
                    }
                    .disabled(isGuidedFirstLog ? !guidedChecklist.isComplete || !contactDetailsValid : (allowsSaving && !isReadyToSave))
                }
            }
        }
        .task(id: location) {
            await updateAddressSuggestions()
        }
    }

    private var guidedChecklist: GuidedFirstLogChecklist {
        GuidedFirstLogChecklist(
            hasEventName: !eventName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
            hasPlace: !location.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
            hasPeopleReached: (Int(peopleReached) ?? 0) > 0,
            hasPointOfContact: !pointOfContact.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        )
    }

    private var contactDetailsValid: Bool {
        (phoneNumber.isEmpty || phoneNumber.count == 10)
            && (email.isEmpty || email.contains("@"))
    }

    private var guidedChecklistSection: some View {
        Section {
            Text(allowsSaving
                ? "Do this once and you know the app. Fill in your first event. Each step checks itself as you go."
                : "Practice mode: complete a practice event to learn the app. Nothing is saved.")
                .font(.callout)
            ForEach(Array(guidedChecklist.items.enumerated()), id: \.offset) { index, item in
                HStack(spacing: 10) {
                    Image(systemName: item.isDone ? "checkmark.circle.fill" : "circle")
                        .foregroundStyle(item.isDone ? Color.ventureGreen : .secondary)
                    Text(item.title)
                        .foregroundStyle(item.isDone ? .secondary : .primary)
                        .strikethrough(item.isDone)
                    Spacer()
                    if guidedChecklist.currentIndex == index {
                        Text("Do this now")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(Color.ventureGreen)
                    }
                }
                .frame(minHeight: 32)
                .accessibilityElement(children: .combine)
                .accessibilityLabel("\(item.title), \(item.isDone ? "done" : "not done")")
            }
            Text("\(guidedChecklist.completedCount) of \(guidedChecklist.items.count) done")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
        } header: {
            Text("Your first log")
        }
    }

    private var guidedSuccess: some View {
        VStack(spacing: 16) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 64))
                .foregroundStyle(Color.ventureGreen)
            Text("You did it")
                .font(.title.weight(.bold))
            Text(allowsSaving
                ? "\(eventName) is saved. Its pin is on the Map and your Reach total went up by \(peopleReached)."
                : "Practice complete. \(eventName) is on your practice map and Reach went up by \(peopleReached). Create a profile in the Profile tab to save real work.")
                .multilineTextAlignment(.center)
            Text("Map shows your pins. Reach shows your totals. Search finds a place. Profile holds your account and organizations.")
                .font(.callout)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Button("See my pin") { dismiss() }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .frame(maxWidth: .infinity)
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func updateAddressSuggestions() async {
        let query = location.trimmingCharacters(in: .whitespacesAndNewlines)
        guard query.count >= 3, query != resolvedLocationName else {
            addressSuggestions = []
            return
        }

        try? await Task.sleep(for: .milliseconds(300))
        guard !Task.isCancelled else { return }

        let request = MKLocalSearch.Request(naturalLanguageQuery: query)
        request.region = CommunityEvent.detroitRegion

        do {
            let response = try await MKLocalSearch(request: request).start()
            addressSuggestions = response.mapItems.prefix(4).compactMap { item in
                // iOS 26 deprecated `MKMapItem.placemark`. Its replacements
                // are `location` (a CLLocation), `address` (a structured
                // MKAddress), and `addressRepresentations` — so the old
                // `placemark.coordinate` becomes `location?.coordinate` and
                // the old `placemark.title` (formatted address) becomes
                // `address?.fullAddress`. `item.name` is not deprecated.
                // `location` is non-optional in iOS 26 (the compiler enforces
                // this — no `?` needed), while `address` is still optional.
                let coordinate = item.placemark.coordinate // iOS 17 compatible; placemark deprecated in iOS 26
                guard CLLocationCoordinate2DIsValid(coordinate) else { return nil }
                let addressString = item.placemark.title
                let name = item.name ?? addressString ?? query
                return AddressLookupResult(
                    name: name,
                    address: addressString ?? name,
                    coordinate: coordinate
                )
            }
        } catch {
            addressSuggestions = []
        }
    }

    private var validationMessages: [String] {
        var messages: [String] = []
        if eventName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            messages.append("Add an event name.")
        }
        if location.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            messages.append("Add a location.")
        } else if selectedCoordinate == nil {
            messages.append("Choose a map suggestion so the pin lands in the right place.")
        }
        if pointOfContact.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            messages.append("Add a point of contact.")
        }
        if !phoneNumber.isEmpty && phoneNumber.count != 10 {
            messages.append("Enter a 10-digit phone number, or leave it blank.")
        }
        if !email.isEmpty && !email.contains("@") {
            messages.append("Enter a valid email address, or leave it blank.")
        }
        if date > .now {
            messages.append("Choose a date and time in the past.")
        }
        return messages
    }

    private var isReadyToSave: Bool {
        validationMessages.isEmpty
    }

    private func nameCharacters(in value: String) -> String {
        value.filter { $0.isLetter || $0.isWhitespace || $0 == "-" || $0 == "'" }
    }
}
