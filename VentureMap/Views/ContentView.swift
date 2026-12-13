import Combine
import SwiftUI

/// The root view of the app. Everything else on screen is shown by (or
/// inside of) this view.
///
/// This is a great first file to read, because it shows off the core
/// SwiftUI building blocks all at once:
///
/// - **`View` protocol**: Every screen/component in SwiftUI is a `struct`
///   that conforms to `View`. The only requirement is a `body` property that
///   describes what to draw. SwiftUI calls `body` every time it needs to
///   redraw this view — which is why `body` should be a pure description of
///   "what should be on screen right now," not a place to do side effects.
///
/// - **`@State`**: A property wrapper for small pieces of data a view *owns*
///   and can change over time (here: which auth screen is active, whether
///   the user has gotten past the splash screen, whether they're a guest).
///   When a `@State` value changes, SwiftUI automatically re-runs `body` to
///   reflect it — you never manually tell the UI to refresh.
///
/// - **`@AppStorage`**: Like `@State`, but automatically persisted to
///   `UserDefaults`. `hasEnteredVentureMap` survives app relaunches, which is
///   how the app remembers "this person has signed in before."
///
/// - **Conditional view building**: `body` is just an `if`/`else if`/`else`
///   chain that returns a different child view depending on current state.
///   SwiftUI is fine with a `body` that returns different view types from
///   different branches, as long as every branch returns *some* `View`.
struct ContentView: View {
    @AppStorage("hasEnteredVentureMap") private var hasEnteredVentureMap = false
    @State private var route: AuthenticationRoute?
    @State private var hasPassedEntry = false
    @State private var isGuest = false
    /// Cold-launch splash hold: a returning user sees the splash and its
    /// value line for about 2.7 seconds (or until they tap) instead of
    /// flashing past it on the way to the map.
    @State private var splashHoldComplete = false
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        Group {
            if let route {
                // `if let route` "unwraps" the optional: inside this block,
                // `route` is guaranteed non-nil, so we can switch on it safely.
                switch route {
                case .signIn:
                    SignInView(
                        // These are **closures** (small inline functions) passed
                        // as arguments. This is how a child view (SignInView)
                        // communicates back up to its parent (ContentView)
                        // without needing to know anything about ContentView
                        // itself — it just calls `onCancel()` or `onComplete()`
                        // when something happens.
                        onCancel: { self.route = nil },
                        onComplete: {
                            hasEnteredVentureMap = true
                            hasPassedEntry = true
                            self.route = nil
                        }
                    )
                case .signUp:
                    SignUpView(
                        onCancel: { self.route = nil },
                        onComplete: {
                            hasEnteredVentureMap = true
                            hasPassedEntry = true
                            self.route = nil
                        }
                    )
                }
            } else if hasPassedEntry && splashHoldComplete && (hasEnteredVentureMap || isGuest) {
                VentureMapHomeView(
                    isGuest: isGuest,
                    onRequireSignIn: {
                        isGuest = false
                        route = .signIn
                    },
                    onRequireSignUp: {
                        isGuest = false
                        route = .signUp
                    },
                    onSignOut: {
                        LocalProfileStore.signOut()
                        returnToSplash()
                    },
                    onDeleteProfile: {
                        // VentureMapHomeView deletes the SwiftData events
                        // and profile defaults before calling this.
                        returnToSplash()
                    }
                )
            } else {
                SplashView(
                    onSignIn: {
                        splashHoldComplete = true
                        route = .signIn
                    },
                    onSignUp: {
                        splashHoldComplete = true
                        route = .signUp
                    },
                    onGuest: {
                        splashHoldComplete = true
                        isGuest = true
                        hasPassedEntry = true
                    },
                    onTapToSkip: { splashHoldComplete = true }
                )
            }
        }
        .task {
            // Hold the cold-launch splash long enough to read. A tap on
            // the splash or any of its buttons ends the hold at once, so
            // this never delays a user who is ready to move.
            try? await Task.sleep(for: .seconds(2.7))
            if !Task.isCancelled {
                splashHoldComplete = true
            }
        }
        .onAppear {
            // Returning users get the brief splash hold above, then the map. `hasPassedEntry` is plain
            // @State, so it resets to false on every cold launch, but
            // `hasEnteredVentureMap` is @AppStorage and survives. Restore
            // the flag from the persisted value so a signed-in user lands
            // straight on the map instead of the splash every time.
            // Guests never set `hasEnteredVentureMap`, so they still see
            // the splash, which is correct: there is nothing to return to.
            if hasEnteredVentureMap {
                hasPassedEntry = true
            }
            skipSplashHoldForPendingActionIfEntered()
        }
        .onChange(of: scenePhase) { _, phase in
            // Warm launch from a shortcut while the splash hold was
            // still running in the background.
            if phase == .active {
                skipSplashHoldForPendingActionIfEntered()
            }
        }
        .onReceive(
            NotificationCenter.default.publisher(
                for: .ventureMapPendingAppAction
            )
        ) { _ in
            // The intent may run after this view is already up (warm
            // launch), in which case neither onAppear nor scenePhase
            // fires again. The home view consumes the request itself;
            // here we only get out of its way.
            skipSplashHoldForPendingActionIfEntered()
        }
    }

    /// A shortcut ("Log outreach in Venture Map") is an explicit ask
    /// to get to work, so a returning signed-in user skips the splash
    /// hold and lands where the home view can act on the request.
    ///
    /// Only a returning user: if nobody has entered yet, this does
    /// nothing and the splash/profile gate stays exactly as it is.
    /// The request waits (see `PendingAppActionStore`) and the home
    /// view consumes it after sign-in, sign-up, or continuing as a
    /// guest — the shortcut never bypasses the gate or fakes a save.
    private func skipSplashHoldForPendingActionIfEntered() {
        guard hasEnteredVentureMap,
              PendingAppActionStore.peek() != nil
        else { return }
        hasPassedEntry = true
        splashHoldComplete = true
    }

    /// Clears only the in-memory entry state after sign out or profile
    /// deletion, so the splash offers sign in, sign up, or guest again.
    private func returnToSplash() {
        route = nil
        isGuest = false
        hasPassedEntry = false
    }
}

// `#Preview` builds a lightweight, Xcode-only preview of this view so you
// can see your UI update live in the canvas without running the whole app
// in the simulator.
#Preview {
    ContentView()
}
