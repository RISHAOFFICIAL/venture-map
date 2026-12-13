import Combine
import SwiftUI
import MapKit
import SwiftData

/// The main app screen after signing in (or entering as a guest): a
/// full-screen map with a header, a reach-stats card, and every sheet the
/// home screen can present.
///
/// This is the single best file in the project for seeing how a non-trivial
/// SwiftUI screen is put together, so it's worth reading top to bottom:
///
/// - **Custom `init`**: Most SwiftUI views get a free memberwise
///   initializer, but this one writes its own because `businesses`,
///   `selectedBusinessID`, `guestEvents`, and `accountName` all need to start with
///   *different* values depending on `isGuest`. Inside a custom init, you
///   must set `@State` properties using the special `_propertyName =
///   State(initialValue: ...)` form (not `propertyName = ...`), because at
///   this point you're configuring the property wrapper itself, before the
///   view has "started."
/// - **Saved events vs practice events**: a signed-in account reads its
///   events from the SwiftData store (`@Query`), so adds and edits survive
///   app relaunches. A guest never touches the store: practice events live
///   only in the in-memory `guestEvents` array, and disappear when the app
///   closes. The computed `events` property below is the single place that
///   picks which list the rest of the screen sees.
/// - **One `@State` per piece of mutable UI state**: every sheet
///   (`selectedTab`, `showsAddEvent`, ...) is just a `Bool`
///   that a `.sheet(isPresented:)` watches. Setting it to `true` is all it
///   takes to present something — no manual presentation/dismissal API.
/// - **`.sheet(item:)`** (used for `detailEvent` and `fullListLocation`) is
///   the optional-driven sibling of `.sheet(isPresented:)`: the sheet shows
///   automatically whenever the bound optional becomes non-nil, and the
///   non-nil value is handed straight into the sheet's content closure.
/// - **View modifier chaining**: body is one `OutreachMap` with a long chain
///   of `.sheet`, `.overlay`, `.safeAreaInset`, etc. attached. Each modifier
///   wraps the view before it, building up behavior layer by layer, in the
///   order they're written.
/// - **Computed `filteredEvents`** re-runs on every redraw, applying the
///   current business/time-range/event-type filters — there's no separate
///   "filtered list" to keep in sync by hand.
/// The four native destinations in the bottom tab bar.
private enum HomeTab: Hashable {
    case map
    case reach
    case search
    case profile
}

struct VentureMapHomeView: View {
    let isGuest: Bool
    let onRequireSignIn: () -> Void
    let onRequireSignUp: () -> Void
    let onSignOut: () -> Void
    let onDeleteProfile: () -> Void
    // The SwiftData context, provided by `MyApp`. Writes (insert, save) go
    // through here; reads come from `storedEvents` below.
    @Environment(\.modelContext) private var modelContext
    // Foreground/background, so a shortcut invoked while the app was
    // already open (warm launch) still gets acted on.
    @Environment(\.scenePhase) private var scenePhase
    // At accessibility text sizes the map header and empty state move
    // into safe-area insets (reserved space) instead of floating over
    // the map, so nothing covers the filters or clips the reach card.
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    // Saved events for a signed-in account, newest first. `@Query` keeps
    // this list live: inserts and edits in the store re-run `body` on their own.
    @Query(sort: \CommunityEvent.date, order: .reverse) private var storedEvents: [CommunityEvent]
    // Practice events for a guest, kept only in memory. Guests never write
    // to the saved store.
    @State private var guestEvents: [CommunityEvent]

    /// The events this screen shows: saved events for a signed-in account,
    /// in-memory practice events for a guest.
    private var events: [CommunityEvent] {
        isGuest ? guestEvents : storedEvents
    }
    // The organization name the person signed in or signed up with.
    @AppStorage("accountOrganization") private var accountName = ""
    @AppStorage("accountLocation") private var accountLocation = ""
    @State private var organizationFocus = "Technology-focused outreach"
    @State private var businesses: [Business]
    // The active business, or nil when the account has none yet (sample
    // data off, user hasn't added a business). The header picker, the
    // profile list, and the add-event flow all handle nil — see
    // `HomeHeader`, `ProfileView`, and the add-event sheet below.
    @State private var selectedBusinessID: UUID?
    @State private var cameraPosition = MapCameraPosition.region(CommunityEvent.detroitRegion)
    @State private var selectedLocation: SelectedLocation?
    @State private var timeRange: TimeRange = .ninetyDays
    @State private var selectedEventType: EventType?
    @State private var selectedTab: HomeTab = .map
    @State private var showsAddEvent = false
    @State private var showsOrganizationGate = false
    // Set while the profile is being deleted, so the reach snapshot
    // stops publishing before the events are wiped — otherwise the
    // now-empty totals could be republished after the deletion
    // cleared the snapshot, and Siri would read a zeroed summary
    // for a profile that no longer exists.
    @State private var isDeletingProfile = false
    @State private var initialLocation = ""
    @State private var detailEvent: CommunityEvent?
    @State private var fullListLocation: SelectedLocation?
    // The guided tour (see `VentureMapTour.swift`): spotlights the real
    // home-screen elements instead of the old swipeable word pages.
    @ObservedObject private var tour = VentureMapTourManager.shared
    // Frames of the tour's anchor views, reported up through
    // `TourFramePreferenceKey` in the window's global coordinate space.
    @State private var tourAnchors: [TourAnchor: CGRect] = [:]
    // True while the callout on screen is one the tour opened itself, so
    // finishing the tour can close it again.
    @State private var tourOpenedCallout = false
    // True while the Add Event sheet is the guided first log.
    @State private var isGuidedFirstLog = false
    // Powers the "center on me" location button above the reach card.
    @State private var userLocationProvider
 = UserLocationProvider()

    init(
        isGuest: Bool,
        onRequireSignIn: @escaping () -> Void,
        onRequireSignUp: @escaping () -> Void,
        onSignOut: @escaping () -> Void,
        onDeleteProfile: @escaping () -> Void
    ) {
        self.isGuest = isGuest
        self.onRequireSignIn = onRequireSignIn
        self.onRequireSignUp = onRequireSignUp
        self.onSignOut = onSignOut
        self.onDeleteProfile = onDeleteProfile
        // Guests get a small, clearly-labeled practice dataset instead of the same
        // data a signed-in account would see, so practice mode never looks "real."
        // Guests always start fresh: practice mode saves nothing.
        if isGuest {
            _businesses = State(initialValue: Business.practiceBusinesses)
            _selectedBusinessID = State(initialValue: Business.practiceBusinesses[0].id)
        } else if let saved = BusinessStore.load() {
            // A returning account restores its own businesses — including
            // ones added in the app, which used to vanish on restart
            // because nothing saved them. With sample data off, any saved
            // sample businesses are dropped: they belong to the demo,
            // not to this account.
            var businesses = saved.businesses
            if !DemoData.isEnabled {
                let sampleIDs = Set(Business.sampleBusinesses.map(\.id))
                businesses.removeAll { sampleIDs.contains($0.id) }
            }
            let selectedID = businesses.contains(where: { $0.id == saved.selectedID })
                ? saved.selectedID
                : businesses.first?.id
            _businesses = State(initialValue: businesses)
            _selectedBusinessID = State(initialValue: selectedID)
        } else if DemoData.isEnabled {
            // First launch with the demo switch on: the class sample
            // businesses, and the sample events are seeded into the
            // SwiftData store below.
            _businesses = State(initialValue: Business.sampleBusinesses)
            _selectedBusinessID = State(initialValue: Business.sampleBusinesses[0].id)
        } else {
            // First launch with the demo switch off (shipping): a new
            // account starts with no businesses at all. The header, the
            // profile, and the tour all guide the user to add their
            // first one.
            _businesses = State(initialValue: [])
            _selectedBusinessID = State(initialValue: nil)
        }
        _guestEvents = State(initialValue: CommunityEvent.practiceEvents)
    }

    var body: some View {
        TabView(selection: $selectedTab) {
            mapTab
                .tabItem { Label("Map", systemImage: "map") }
                .tag(HomeTab.map)

            ReachOverviewView(
                events: events,
                onUpdateEvent: updateEvent,
                showsCloseButton: false,
                onAddEvent: openAddEvent
            )
            .tabItem { Label("Reach", systemImage: "chart.bar") }
            .tag(HomeTab.reach)

            LocationSearchView(
                events: searchEvents,
                otherOrganizationEventCount: events.count - searchEvents.count,
                scopeDescription: searchScopeDescription,
                onSelectEvent: revealEventOnMap,
                onAddAtPlace: { place in
                    initialLocation = place
                    if ensureOrganization() {
                        showsAddEvent = true
                    }
                },
                onAddEvent: openAddEvent
            )
            .tabItem { Label("Search", systemImage: "magnifyingglass") }
            .tag(HomeTab.search)

            ProfileView(
                accountName: $accountName,
                organizationFocus: $organizationFocus,
                businesses: $businesses,
                selectedBusinessID: $selectedBusinessID,
                allowsSaving: !isGuest,
                onRequireSignIn: onRequireSignIn,
                onRequireSignUp: onRequireSignUp,
                onSelectGuestFeature: openGuestFeature,
                onReplayTour: {
                    selectedTab = .map
                    tour.startAgain(isGuest: isGuest)
                },
                onSignOut: onSignOut,
                onDeleteProfile: deleteProfile,
                showsCloseButton: false,
                onAddEvent: openAddEvent,
                onMakeBackup: isGuest ? nil : { makeBackup() },
                onImportBackup: isGuest ? nil : { importBackup($0) }
            )
            .tabItem { Label("Profile", systemImage: "person.crop.circle") }
            .tag(HomeTab.profile)
        }
        .background(TabBarFrameReporter(onFrame: handleTabBarFrame))
        .sheet(isPresented: $showsOrganizationGate) {
            AddBusinessFirstView {
                showsOrganizationGate = false
                selectedTab = .profile
            }
            .presentationDetents([.medium])
        }
        .sheet(isPresented: $showsAddEvent) {
            Group {
                if let businessID = selectedBusinessID {
                    AddEventView(
                        initialLocation: initialLocation,
                        businessID: businessID,
                        allowsSaving: !isGuest,
                        isGuidedFirstLog: isGuidedFirstLog,
                        onGuidedSkip: { tour.skip() },
                        onGuidedComplete: { tour.completeGuidedFirstLog() },
                        onRequireSignIn: onRequireSignIn
                    ) { event in
                        if isGuest {
                            guestEvents.append(event)
                        } else {
                            modelContext.insert(event)
                            try? modelContext.save()
                        }
                        selectedTab = .map
                        cameraPosition = .region(
                            MKCoordinateRegion(
                                center: event.coordinate,
                                span: MKCoordinateSpan(latitudeDelta: 0.08, longitudeDelta: 0.08)
                            )
                        )
                    }
                } else {
                    AddBusinessFirstView {
                        showsAddEvent = false
                        selectedTab = .profile
                    }
                }
            }
            .presentationDetents([.fraction(0.78)])
            .presentationDragIndicator(.visible)
        }
        .sheet(item: $detailEvent) { event in
            EventDetailView(event: event, onSave: updateEvent)
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
        }
        .sheet(item: $fullListLocation) { selection in
            // Same scope as the pin that opened it, so the sheet's
            // count matches the callout's.
            LocationEventsView(
                location: selection.location,
                events: filteredEvents.filter { $0.location == selection.location },
                onUpdateEvent: updateEvent
            )
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
        .onPreferenceChange(TourFramePreferenceKey.self) { frames in
            var merged = frames
            if let tabBar = tourAnchors[.tabBar] {
                merged[.tabBar] = tabBar
            }
            tourAnchors = merged
        }
        .onAppear {
            tour.startAutomaticallyIfNeeded(isGuest: isGuest)
            openGuidedFirstLogIfNeeded()
            // Cold launch (or just past the gate): act on a shortcut
            // request now, unless the tour just started — then the
            // request waits for the tour to finish, below.
            consumePendingAppActionIfReady()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                consumePendingAppActionIfReady()
            }
        }
        .onReceive(
            NotificationCenter.default.publisher(
                for: .ventureMapPendingAppAction
            )
        ) { _ in
            // Warm launch where the intent ran after the app was
            // already active, so scenePhase never changed.
            consumePendingAppActionIfReady()
        }
        .onChange(of: isPresentingSheet) { _, isPresenting in
            // A request that arrived while a sheet was up waits here
            // instead of fighting the presentation.
            if !isPresenting {
                consumePendingAppActionIfReady()
            }
        }
        .onChange(of: showsAddEvent) { _, isShowing in
            if !isShowing {
                if isGuidedFirstLog && tour.isShowing { tour.skip() }
                isGuidedFirstLog = false
            }
        }
        .onChange(of: selectedBusinessID) { _, _ in
            openGuidedFirstLogIfNeeded()
        }
        .onChange(of: publishedReachSnapshot, initial: true) { _, snapshot in
            // Keep the snapshot Siri reads in step with the saved
            // events. Guests publish nothing: practice numbers are
            // never read back as real reach.
            if let snapshot {
                ReachSnapshotStore.save(snapshot)
            }
        }
        .onChange(of: tour.step) { _, _ in
            prepareTourStep()
        }
        .onChange(of: tour.isShowing) { _, isShowing in
            if isShowing {
                openGuidedFirstLogIfNeeded()
            } else {
                clearTourCallout()
                // A shortcut request that waited out the tour.
                consumePendingAppActionIfReady()
            }
        }
        .onChange(of: businesses) { _, _ in
            saveBusinessesIfSignedIn()
        }
        .onChange(of: selectedBusinessID) { _, _ in
            saveBusinessesIfSignedIn()
        }
        .task {
            seedSampleEventsIfNeeded()
        }
    }

    /// Guided first log replaces the passive tour: instead of tapping
    /// Next through highlights, the user completes their first real
    /// (signed-in) or practice (guest) Log outreach with a checklist.
    private func openGuidedFirstLogIfNeeded() {
        guard tour.isShowing, selectedBusinessID != nil, !showsAddEvent else { return }
        selectedTab = .map
        isGuidedFirstLog = true
        showsAddEvent = true
    }

    private func handleTabBarFrame(_ frame: CGRect) {
        if let current = tourAnchors[.tabBar],
           abs(current.minX - frame.minX) < 0.5,
           abs(current.minY - frame.minY) < 0.5,
           abs(current.width - frame.width) < 0.5,
           abs(current.height - frame.height) < 0.5 {
            return
        }
        tourAnchors[.tabBar] = frame
    }

    /// The map destination. Business and filter controls float over the
    /// map; Add is a native toolbar action instead of a custom header button.
    ///
    /// At accessibility text sizes the header moves into a top
    /// safe-area inset and the empty state into the bottom inset
    /// (reserved space, like the reach card) instead of floating
    /// overlays. Dec 13 AX5 verification showed the floating empty
    /// card covering the header and filters and clipping the reach
    /// card to fragments; reserved insets cannot overlap either.
    private var mapTab: some View {
        NavigationStack {
            OutreachMap(
                events: filteredEvents,
                cameraPosition: $cameraPosition,
                selectedLocation: $selectedLocation,
                onSelectEvent: { event in detailEvent = event },
                onShowAllEvents: { location in fullListLocation = location }
            )
            .ignoresSafeArea(.container, edges: .horizontal)
            .safeAreaInset(edge: .top) {
                if dynamicTypeSize.isAccessibilitySize {
                    mapHeader
                        .padding(.horizontal, 12)
                        .padding(.top, 10)
                        .padding(.bottom, 8)
                }
            }
            .safeAreaInset(edge: .bottom) {
                // Reserving this space (rather than floating UI over the map) keeps
                // MapKit's required Apple logo and legal link clear of our custom UI, per HIG.
                VStack(spacing: 10) {
                    if dynamicTypeSize.isAccessibilitySize && filteredEvents.isEmpty {
                        mapEmptyStateCompact
                    }

                    // One clear first action. The old screen offered a
                    // small + in the corner, filters, pins, and stats
                    // with no obvious starting point (Risha, Dec 13:
                    // "I look at it and don't know what to do").
                    HStack(spacing: 10) {
                        Button(action: openAddEvent) {
                            Label("Log outreach", systemImage: "plus.circle.fill")
                                .font(.headline)
                                .frame(maxWidth: .infinity, minHeight: 54)
                        }
                        .buttonStyle(.borderedProminent)
                        .tourAnchor(.logButton)
                        .accessibilityHint(isGuest ? "Practice only. Nothing is saved." : "Add an event you held")

                        Button {
                            centerOnUserLocation()
                        } label: {
                            Image(systemName: "location.fill")
                                .font(.title2)
                                .foregroundStyle(.primary)
                                .frame(width: 54, height: 54)
                                .background(.regularMaterial, in: Circle())
                                .shadow(radius: 2)
                        }
                        .accessibilityLabel("Center map on my location")
                    }

                    Button {
                        selectedTab = .reach
                    } label: {
                        ReachCard(
                            events: filteredEvents,
                            scopeTitle: EventScope.mapScopeTitle(
                                timeRange: timeRange,
                                eventType: selectedEventType
                            )
                        )
                    }
                    .buttonStyle(.plain)
                    .tourAnchor(.reachCard)
                    .accessibilityLabel("Open your reach overview")
                    .accessibilityValue(reachCardAccessibilityValue)
                }
                .padding(.horizontal, 10)
                .padding(.bottom, 10)
            }
            .overlay(alignment: .top) {
                if !dynamicTypeSize.isAccessibilitySize {
                    mapHeader
                        .padding(.horizontal, 12)
                        .padding(.top, 10)
                }
            }
            .overlay {
                if !dynamicTypeSize.isAccessibilitySize && filteredEvents.isEmpty {
                    mapEmptyState
                        .padding(.horizontal, 24)
                        .offset(y: -40)
                }
            }
            .navigationTitle("Venture Map")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    /// Organization picker plus filter chips, floated over the map at
    /// standard text sizes and reserved above it at accessibility
    /// sizes (see `mapTab`).
    private var mapHeader: some View {
        VStack(spacing: 8) {
            HomeHeader(
                timeRange: $timeRange,
                selectedEventType: $selectedEventType,
                businesses: businesses,
                selectedBusinessID: $selectedBusinessID,
                showsAllOrganizationsOption: showsAllOrganizationsOption,
                onOpenProfile: { selectedTab = .profile }
            )

            if isGuest {
                PracticeModeBanner()
            }
        }
    }

    /// What VoiceOver reads for the reach card button, whose label is
    /// the action ("Open your reach overview"): the filtered totals
    /// and their scope, with correct pluralization.
    private var reachCardAccessibilityValue: String {
        let people = filteredEvents.reduce(0) { $0 + $1.peopleReached }
        let neighborhoods = Set(filteredEvents.map(\.neighborhood)).count
        return "\(CountText.people(people)) reached, "
            + "\(CountText.events(filteredEvents.count)) across "
            + "\(CountText.neighborhoods(neighborhoods)), "
            + EventScope.mapScopeTitle(timeRange: timeRange, eventType: selectedEventType)
    }

    /// Whether any sheet this view owns is currently up. A pending
    /// shortcut request waits for a clear screen rather than asking
    /// SwiftUI to present over an existing sheet.
    private var isPresentingSheet: Bool {
        showsAddEvent || showsOrganizationGate
            || detailEvent != nil || fullListLocation != nil
    }

    /// Acts on a pending App Intent request ("Log outreach in Venture
    /// Map", "Open my reach…") when this screen can actually honor it:
    /// past the gate (this view only exists then), tour finished, no
    /// sheet already up. Otherwise the request stays stored — it is
    /// retried when the tour ends or the sheet closes, and it expires
    /// on its own if the person never gets there.
    ///
    /// Guest and signed-in both land in the real flow: a guest gets
    /// the practice Add Event sheet (nothing saves), a signed-in
    /// profile with no organization gets the same organization gate
    /// the + button shows. The shortcut adds no shortcut around
    /// either rule.
    private func consumePendingAppActionIfReady() {
        guard !tour.isShowing, !isPresentingSheet,
              let action = PendingAppActionStore.consume()
        else { return }
        switch action {
        case .addEvent:
            selectedTab = .map
            openAddEvent()
        case .openReach:
            selectedTab = .reach
        }
    }

    /// The reach totals published for the Siri summary intent, or nil
    /// for a guest. Matches the Reach tab: every saved event for the
    /// profile, unfiltered, with the top spot ranked by people
    /// reached and then event count — the same ranking
    /// `ReachOverviewView` shows. Because this is computed from the
    /// live `@Query`, any add, edit, delete, import, or seeding
    /// republishes it through the `onChange` above.
    private var publishedReachSnapshot: ReachSnapshot? {
        guard !isGuest, !isDeletingProfile else { return nil }
        var peopleByLocation: [String: Int] = [:]
        var eventsByLocation: [String: Int] = [:]
        var totalPeople = 0
        for event in storedEvents {
            peopleByLocation[event.location, default: 0] += event.peopleReached
            eventsByLocation[event.location, default: 0] += 1
            totalPeople += event.peopleReached
        }
        var topLocation: String?
        var topPeople = -1
        var topEvents = -1
        for (location, people) in peopleByLocation {
            let count = eventsByLocation[location] ?? 0
            if people > topPeople || (people == topPeople && count > topEvents) {
                topLocation = location
                topPeople = people
                topEvents = count
            }
        }
        return ReachSnapshot(
            totalPeople: totalPeople,
            eventCount: storedEvents.count,
            neighborhoodCount: Set(storedEvents.map(\.neighborhood)).count,
            topLocation: topLocation
        )
    }

    /// Opens Add Event from any tab's toolbar. A signed-in profile with
    /// no organization yet gets one created from the account name, so Add
    /// never silently teleports to another tab.
    private func openAddEvent() {
        initialLocation = ""
        if ensureOrganization() {
            showsAddEvent = true
        }
    }

    /// Makes sure an organization exists to own a new event. Returns false
    /// only when there is no account name to create one from; then the
    /// Profile tab is where the person names their organization.
    @discardableResult
    private func ensureOrganization() -> Bool {
        if selectedBusinessID != nil { return true }
        if let first = businesses.first {
            selectedBusinessID = first.id
            return true
        }
        let name = accountName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !isGuest, !name.isEmpty else {
            showsOrganizationGate = true
            return false
        }
        let location = accountLocation.trimmingCharacters(in: .whitespacesAndNewlines)
        let organization = Business(
            name: name,
            location: location.isEmpty ? "Detroit, MI" : location
        )
        businesses.append(organization)
        selectedBusinessID = organization.id
        return true
    }

    /// Why the map is empty right now, or nil when it has pins.
    /// Drives the empty-state copy and button, so the button offered
    /// is always one that actually fixes the emptiness.
    private var mapEmptyReason: EventScope.MapEmptyReason? {
        EventScope.mapEmptyReason(
            events,
            selectedBusinessID: selectedBusinessID,
            timeRange: timeRange,
            eventType: selectedEventType
        )
    }

    private func mapEmptyTitle(for reason: EventScope.MapEmptyReason) -> String {
        switch reason {
        case .noEventsYet:
            "No events on your map yet"
        case .noEventsForOrganization(_):
            "No events for this organization yet"
        case .filteredOut(_):
            "No events match these filters"
        }
    }

    private func mapEmptyMessage(for reason: EventScope.MapEmptyReason) -> String {
        switch reason {
        case .noEventsYet:
            "Log your first event and it will appear here as a pin."
        case .noEventsForOrganization(let otherEventCount):
            "\(CountText.events(otherEventCount)) saved under another organization. "
                + "Reach counts all organizations, all time."
        case .filteredOut(let hiddenEventCount):
            "\(CountText.events(hiddenEventCount)) saved outside the current filters. "
                + "Reach counts all time."
        }
    }

    /// The empty state's main fix-it button for each reason.
    @ViewBuilder
    private func mapEmptyPrimaryButton(for reason: EventScope.MapEmptyReason) -> some View {
        switch reason {
        case .noEventsYet:
            Button("Add Event", action: openAddEvent)
                .buttonStyle(.borderedProminent)
                .frame(minHeight: 44)
        case .noEventsForOrganization(_):
            Button("Show All Organizations") {
                selectedBusinessID = nil
            }
            .buttonStyle(.borderedProminent)
            .frame(minHeight: 44)
        case .filteredOut(_):
            Button("Clear Filters") {
                timeRange = .allTime
                selectedEventType = nil
            }
            .buttonStyle(.borderedProminent)
            .frame(minHeight: 44)
        }
    }

    /// Explains an empty map instead of leaving a blank Detroit.
    /// The copy names the real reason (nothing logged, another
    /// organization's events, or filters hiding everything) instead
    /// of always blaming the filters — Dec 13 verification found
    /// "Clear Filters" offered when no filter change could help.
    @ViewBuilder
    private var mapEmptyState: some View {
        if let reason = mapEmptyReason {
            VStack(spacing: 10) {
                Image(systemName: "mappin.slash")
                    .font(.title2)
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
                Text(mapEmptyTitle(for: reason))
                    .font(.headline)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                Text(mapEmptyMessage(for: reason))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                mapEmptyPrimaryButton(for: reason)
                if case .noEventsForOrganization(_) = reason {
                    Button("Add Event", action: openAddEvent)
                        .buttonStyle(.bordered)
                        .frame(minHeight: 44)
                }
            }
            .padding(18)
            .tourAnchor(.emptyState)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .shadow(radius: 4)
        }
    }

    /// The accessibility-size empty state: title and the fix-it
    /// button only, reserved in the bottom inset above the reach
    /// card (see `mapTab`) so it never covers the header, filters,
    /// or card. The full explanation stays one tap away in the
    /// scope lines on the card and Reach tab.
    @ViewBuilder
    private var mapEmptyStateCompact: some View {
        if let reason = mapEmptyReason {
            VStack(alignment: .leading, spacing: 8) {
                Text(mapEmptyTitle(for: reason))
                    .font(.subheadline.weight(.semibold))
                    .fixedSize(horizontal: false, vertical: true)
                mapEmptyPrimaryButton(for: reason)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .shadow(radius: 4)
        }
    }

    /// First launch for a signed-in account starts with the sample events,
    /// so the map is never empty — but only while the demo switch is on
    /// (see `DemoData`). With the switch off, a new account starts with
    /// an empty store and adds its own events. This only ever inserts
    /// once: after seeding, the store is no longer empty, so later
    /// launches skip it. Guests never reach this — their practice events
    /// stay in memory only.
    private func seedSampleEventsIfNeeded() {
        guard !isGuest, DemoData.isEnabled else { return }
        let descriptor = FetchDescriptor<CommunityEvent>()
        guard let existing = try? modelContext.fetch(descriptor), existing.isEmpty else { return }
        for event in CommunityEvent.sampleEvents {
            modelContext.insert(event)
        }
        try? modelContext.save()
    }

    /// Saves the signed-in account's businesses (and which one is
    /// active) so they survive app relaunches. Guests never save:
    /// practice mode always starts fresh.
    private func saveBusinessesIfSignedIn() {
        guard !isGuest else { return }
        BusinessStore.save(businesses: businesses, selectedID: selectedBusinessID)
    }

    private func makeBackup() -> VentureMapBackup {
        VentureMapBackup(
            organizationName: accountName,
            email: UserDefaults.standard.string(forKey: "accountEmail") ?? "",
            location: accountLocation,
            outreachFocus: organizationFocus,
            organizations: businesses,
            selectedOrganizationID: selectedBusinessID,
            events: storedEvents.map(VentureMapBackup.BackupEvent.init(event:))
        )
    }

    private func importBackup(_ backup: VentureMapBackup) {
        accountName = backup.organizationName
        accountLocation = backup.location
        organizationFocus = backup.outreachFocus
        UserDefaults.standard.set(backup.email, forKey: "accountEmail")
        businesses = backup.organizations
        selectedBusinessID = backup.organizations.contains(where: { $0.id == backup.selectedOrganizationID })
            ? backup.selectedOrganizationID
            : backup.organizations.first?.id
        storedEvents.forEach(modelContext.delete)
        backup.events.forEach { modelContext.insert($0.makeEvent()) }
        try? modelContext.save()
        selectedLocation = nil
    }

    /// Permanently deletes this local profile: every saved event in
    /// SwiftData, then the account, remembered sign-in, and businesses in
    /// UserDefaults. Guest practice data is in memory only and untouched.
    private func deleteProfile() {
        guard !isGuest else { return }
        isDeletingProfile = true
        storedEvents.forEach(modelContext.delete)
        try? modelContext.save()
        LocalProfileStore.deleteProfile()
        onDeleteProfile()
    }

    /// Centers the map on the user's current location with an animation.
    /// The provider asks for location permission first if needed; when the
    /// coordinate arrives, the camera moves to it.
    private func centerOnUserLocation() {
        userLocationProvider.requestLocation { coordinate in
            withAnimation {
                cameraPosition = .region(
                    MKCoordinateRegion(
                        center: coordinate,
                        span: MKCoordinateSpan(latitudeDelta: 0.08, longitudeDelta: 0.08)
                    )
                )
            }
        }
    }

    /// Takes a guest from the profile's "What you can do" list to the real
    /// part of the app that row describes. The profile closes itself first.
    private func openGuestFeature(_ feature: GuestFeature) {
        switch feature {
        case .exploreMap:
            selectedTab = .map
        case .addEvent:
            openAddEvent()
        case .checkReach:
            selectedTab = .reach
        case .saveProgress:
            onRequireSignUp()
        case .replayTour:
            selectedTab = .map
            tour.startAgain(isGuest: true)
        }
    }

    /// Sets the real screen up for the tour's current step. Only the pin
    /// step needs setup: it opens the first event's callout so the tour can
    /// spotlight a real callout, and moves the camera so the callout is on
    /// screen. If the filters hide every event, there is nothing to open
    /// and the step falls back to spotlighting the map. Moving past the pin
    /// step closes the callout again, so it doesn't sit dimmed in the
    /// middle of the screen for the rest of the tour.
    private func prepareTourStep() {
        guard tour.isShowing else { return }
        guard tour.currentStep.anchor == .callout else {
            clearTourCallout()
            return
        }
        guard !tourOpenedCallout else { return }
        guard let first = filteredEvents.first else { return }
        tourOpenedCallout = true
        withAnimation {
            selectedLocation = SelectedLocation(location: first.location)
            cameraPosition = .region(
                MKCoordinateRegion(
                    center: first.coordinate,
                    span: MKCoordinateSpan(latitudeDelta: 0.08, longitudeDelta: 0.08)
                )
            )
        }
    }

    /// Closes the callout the tour opened, if it opened one. Runs when the
    /// tour moves past the pin step, finishes, or is skipped, so the guest
    /// lands back on a clean map.
    private func clearTourCallout() {
        guard tourOpenedCallout else { return }
        tourOpenedCallout = false
        selectedLocation = nil
    }

    /// Events the Map tab plots: selected organization (all
    /// organizations when none is selected) inside the date/type
    /// filters. See `EventScope` for why the scopes differ per tab.
    private var filteredEvents: [CommunityEvent] {
        EventScope.mapEvents(
            events,
            selectedBusinessID: selectedBusinessID,
            timeRange: timeRange,
            eventType: selectedEventType
        )
    }

    /// Events the Search tab can find: same organization scope as
    /// the map, but all time and all types.
    private var searchEvents: [CommunityEvent] {
        EventScope.searchEvents(events, selectedBusinessID: selectedBusinessID)
    }

    private var selectedOrganizationName: String {
        businesses.first(where: { $0.id == selectedBusinessID })?.name
            ?? "All organizations"
    }

    private var searchScopeDescription: String {
        "All time · \(selectedOrganizationName)"
    }

    /// Whether the organization picker offers "All organizations":
    /// more than one organization, already viewing all of them, or
    /// saved events belonging to an organization no longer in the
    /// list (sample data stripped, organization deleted) that would
    /// otherwise have no way back onto the map.
    private var showsAllOrganizationsOption: Bool {
        if businesses.count > 1 { return true }
        if selectedBusinessID == nil && !businesses.isEmpty { return true }
        return events.contains { event in
            !businesses.contains(where: { $0.id == event.businessID })
        }
    }

    /// Opens the Map tab on a search result, widening the scope
    /// first so the pin is actually plotted: switch to the event's
    /// organization (or All organizations when it is not in the
    /// list), and clear any date/type filter that would hide it.
    /// Search is all-time, so without this an old event's pin would
    /// simply not be there.
    private func revealEventOnMap(_ event: CommunityEvent) {
        if businesses.contains(where: { $0.id == event.businessID }) {
            selectedBusinessID = event.businessID
        } else {
            selectedBusinessID = nil
        }
        if !timeRange.includes(event.date) {
            timeRange = .allTime
        }
        if let currentType = selectedEventType, currentType != event.eventType {
            selectedEventType = nil
        }
        selectedTab = .map
        selectedLocation = SelectedLocation(location: event.location)
        cameraPosition = .region(
            MKCoordinateRegion(
                center: event.coordinate,
                span: MKCoordinateSpan(latitudeDelta: 0.08, longitudeDelta: 0.08)
            )
        )
    }

    // The edit sheets hand back a detached copy (see `CommunityEvent`), so
    // saving means finding the real event with the same `id` and copying the
    // edited values onto it. For a guest, the "real" event lives in the
    // in-memory practice array; for a signed-in account, it lives in the
    // SwiftData store, and `save()` writes the change to disk.
    private func updateEvent(_ updatedEvent: CommunityEvent) {
        if isGuest {
            guard let index = guestEvents.firstIndex(where: { $0.id == updatedEvent.id }) else { return }
            guestEvents[index] = updatedEvent
            return
        }
        guard let stored = storedEvents.first(where: { $0.id == updatedEvent.id }) else { return }
        stored.update(from: updatedEvent)
        try? modelContext.save()
    }
}

/// Saves and loads the signed-in account's businesses list (and which
/// business is active) as JSON in UserDefaults.
///
/// Why this exists: events live in the SwiftData store and survive
/// relaunches, but the businesses list used to live only in `@State` —
/// so a business added in the app vanished on restart, and its events
/// became invisible (nothing in the list matched their business id
/// anymore). Saving the list next to the store keeps the two in step.
///
/// The keys are namespaced (`venturemap.*`) so they never collide with
/// the auth keys (`accountOrganization`, `staysSignedIn`, ...).
private enum BusinessStore {
    private static let businessesKey = "venturemap.savedBusinesses"
    private static let selectedIDKey = "venturemap.selectedBusinessID"

    /// Returns the saved businesses and the saved active business, or
    /// nil when nothing was ever saved (a first launch).
    static func load() -> (businesses: [Business], selectedID: UUID?)? {
        guard let data = UserDefaults.standard.data(forKey: businessesKey),
              let businesses = try? JSONDecoder().decode([Business].self, from: data)
        else { return nil }
        let selectedID = UserDefaults.standard.string(forKey: selectedIDKey)
            .flatMap(UUID.init(uuidString:))
        return (businesses, selectedID)
    }

    static func save(businesses: [Business], selectedID: UUID?) {
        if let data = try? JSONEncoder().encode(businesses) {
            UserDefaults.standard.set(data, forKey: businessesKey)
        }
        UserDefaults.standard.set(selectedID?.uuidString, forKey: selectedIDKey)
    }
}

/// Shown when the add-event sheet opens with no business to attach the
/// event to (sample data off, user hasn't added a business yet). The +
/// button and the search "add at place" row both route to the profile
/// first, so this is normally unreachable — but the sheet can be opened
/// from more than one place, so the prompt exists rather than the form
/// opening with nowhere to save to.
private struct AddBusinessFirstView: View {
    @Environment(\.dismiss) private var dismiss
    let onAddBusiness: () -> Void

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                Image(systemName: "building.2")
                    .font(.largeTitle)
                    .foregroundStyle(.secondary)
                Text("Name your organization")
                    .font(.headline)
                Text("Events belong to an organization. Add yours in Profile, then you can start logging events.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                Button("Go to Profile") {
                    onAddBusiness()
                }
                .buttonStyle(.borderedProminent)
                .frame(minHeight: 44)
            }
            .padding()
            .navigationTitle("Add Event")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .frame(minHeight: 44)
                }
            }
        }
    }
}
