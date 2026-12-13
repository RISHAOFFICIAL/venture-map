import SwiftUI
import Combine
import UIKit

/// Guided tour over the real Map screen.
///
/// Dec 13 redesign, from Risha's phone screenshots: the old tour
/// highlighted almost the whole screen first, its ring glided between
/// steps so it was photographed between targets, the tip card used a
/// fixed offset and covered the reach stats, and "tap the glowing
/// spot" never said what to do first. This version has four steps,
/// each anchored to one real element, no glide animation, a measured
/// tip card placed clear of the highlighted element, and explicit
/// Skip / Next buttons inside the card.

enum TourAnchor: Hashable {
    case logButton
    case callout
    case emptyState
    case reachCard
    case tabBar
}

struct TourFramePreferenceKey: PreferenceKey {
    static var defaultValue: [TourAnchor: CGRect] = [:]
    static func reduce(value: inout [TourAnchor: CGRect], nextValue: () -> [TourAnchor: CGRect]) {
        value.merge(nextValue()) { _, new in new }
    }
}

extension View {
    /// Reports this view's frame in window (global) coordinates.
    func tourAnchor(_ anchor: TourAnchor) -> some View {
        background(
            GeometryReader { proxy in
                Color.clear.preference(
                    key: TourFramePreferenceKey.self,
                    value: [anchor: proxy.frame(in: .global)]
                )
            }
        )
    }
}

/// Native tab items do not report SwiftUI frames, and guessing the
/// tab bar's rectangle from screen height put the old ring in the
/// wrong place. This finds the real `UITabBar` in the window and
/// reports its exact frame in window coordinates.
struct TabBarFrameReporter: UIViewRepresentable {
    let onFrame: (CGRect) -> Void

    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        view.isUserInteractionEnabled = false
        view.backgroundColor = .clear
        report(from: view)
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        report(from: uiView)
    }

    private func report(from view: UIView) {
        DispatchQueue.main.async {
            guard let window = view.window,
                  let tabBar = Self.findTabBar(in: window)
            else { return }
            onFrame(tabBar.convert(tabBar.bounds, to: nil))
        }
    }

    private static func findTabBar(in view: UIView) -> UITabBar? {
        if let tabBar = view as? UITabBar, !tabBar.isHidden, tabBar.alpha > 0 {
            return tabBar
        }
        for subview in view.subviews {
            if let found = findTabBar(in: subview) {
                return found
            }
        }
        return nil
    }
}

struct TourStep: Identifiable {
    let id: Int
    let anchor: TourAnchor
    let title: String
    let tip: String
}

final class VentureMapTourManager: ObservableObject {
    static let shared = VentureMapTourManager()

    @Published private(set) var isShowing = false
    @Published private(set) var step = 0
    @Published private(set) var isGuest = true

    var steps: [TourStep] {
        [
            TourStep(
                id: 0,
                anchor: .logButton,
                title: "Start here",
                tip: isGuest
                    ? "Tap Log outreach to practice adding an event. Practice is not saved."
                    : "Tap Log outreach after an event. Add where you went and how many people you reached."
            ),
            TourStep(
                id: 1,
                anchor: .callout,
                title: "Your pins",
                tip: isGuest || DemoData.isEnabled
                    ? "Each pin is a place where outreach happened. Tap a pin to see the event there."
                    : "Events you log appear here as pins. Tap a pin to see the event there."
            ),
            TourStep(
                id: 2,
                anchor: .reachCard,
                title: "Your reach",
                tip: "This is your total: people reached, events logged, and neighborhoods covered. Tap it for the full breakdown."
            ),
            TourStep(
                id: 3,
                anchor: .tabBar,
                title: "Four tabs",
                tip: isGuest
                    ? "Map shows your pins. Reach shows your totals. Search finds a place. Profile is where you create a profile so your work is saved."
                    : "Map shows your pins. Reach shows your totals. Search finds a place. Profile holds your account and organizations."
            ),
        ]
    }

    // v2: the Dec 13 redesign. Anyone who saw the old tour sees the
    // new one once, because the old one did not teach the screen.
    private let doneKey = "venturemap.guidedFirstLogDone.v3"

    private init() {}

    var currentStep: TourStep {
        steps[min(max(step, 0), steps.count - 1)]
    }

    var isLastStep: Bool { step >= steps.count - 1 }

    var isDone: Bool {
        UserDefaults.standard.bool(forKey: doneKey)
    }

    func startAutomaticallyIfNeeded(isGuest: Bool) {
        guard !isDone, !isShowing else { return }
        self.isGuest = isGuest
        step = 0
        isShowing = true
    }

    func startAgain(isGuest: Bool) {
        self.isGuest = isGuest
        step = 0
        isShowing = true
    }

    func advance() {
        if isLastStep {
            finish()
        } else {
            step += 1
        }
    }

    func skip() { finish() }

    /// The guided first log was completed with a real (signed-in) or
    /// practice (guest) event. Same done flag as skipping: either way
    /// it never auto-opens again.
    func completeGuidedFirstLog() { finish() }

    private func finish() {
        UserDefaults.standard.set(true, forKey: doneKey)
        isShowing = false
    }
}

struct SpotlightShape: Shape {
    var hole: CGRect
    var cornerRadius: CGFloat = 16

    func path(in rect: CGRect) -> Path {
        var path = Path(rect)
        path.addRoundedRect(
            in: hole,
            cornerSize: CGSize(width: cornerRadius, height: cornerRadius)
        )
        return path
    }
}

struct VentureMapTourOverlay: View {
    @ObservedObject private var tour = VentureMapTourManager.shared
    /// Anchor frames in window (global) coordinates.
    let anchors: [TourAnchor: CGRect]
    @State private var cardHeight: CGFloat = 170

    var body: some View {
        GeometryReader { geometry in
            let size = geometry.size
            // Anchors are measured in window coordinates; this overlay
            // may not start at the window origin. Convert, do not assume.
            let origin = geometry.frame(in: .global).origin
            let hole = holeRect(for: tour.currentStep.anchor, origin: origin, in: size)

            ZStack {
                SpotlightShape(hole: hole)
                    .fill(Color.black.opacity(0.62), style: FillStyle(eoFill: true))
                    .contentShape(Rectangle())

                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(Color.white, lineWidth: 3)
                    .frame(width: hole.width, height: hole.height)
                    .position(x: hole.midX, y: hole.midY)
                    .shadow(color: .white.opacity(0.7), radius: 8)
                    .allowsHitTesting(false)

                tipCard(width: size.width - 28)
                    .background(
                        GeometryReader { cardProxy in
                            Color.clear
                                .onAppear { cardHeight = cardProxy.size.height }
                                .onChange(of: cardProxy.size.height) { _, height in
                                    cardHeight = height
                                }
                        }
                    )
                    .position(
                        x: size.width / 2,
                        y: cardCenterY(hole: hole, in: size, insets: geometry.safeAreaInsets)
                    )
            }
        }
        // No step animation: the ring jumps straight onto its element.
        // The old glide meant the ring spent its life between targets.
    }

    private func holeRect(for anchor: TourAnchor, origin: CGPoint, in size: CGSize) -> CGRect {
        let frame = anchors[anchor] ?? (anchor == .callout ? anchors[.emptyState] : nil)
        guard let frame else {
            // Anchor not reported yet (callout still opening). A small
            // centered hole, never the whole screen.
            return CGRect(x: size.width / 2 - 60, y: size.height / 2 - 40, width: 120, height: 80)
        }
        let local = frame.offsetBy(dx: -origin.x, dy: -origin.y)
        return local.insetBy(dx: -6, dy: -6)
    }

    /// Places the measured card clear of the highlighted element:
    /// above it when the element sits in the lower half, below it
    /// otherwise, clamped inside the safe area. The card never covers
    /// the element it describes or the stats under it.
    private func cardCenterY(hole: CGRect, in size: CGSize, insets: EdgeInsets) -> CGFloat {
        let gap: CGFloat = 16
        let half = cardHeight / 2
        let topLimit = insets.top + half + 8
        let bottomLimit = size.height - insets.bottom - half - 8

        if hole.midY > size.height * 0.45 {
            return max(hole.minY - gap - half, topLimit)
        }
        return min(hole.maxY + gap + half, bottomLimit)
    }

    private func tipCard(width: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text(tour.currentStep.title)
                    .font(.title3.weight(.bold))
                    .foregroundStyle(.white)
                Spacer()
                Text("\(tour.step + 1) of \(tour.steps.count)")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.65))
            }

            Text(tour.currentStep.tip)
                .font(.body)
                .foregroundStyle(.white)
                .fixedSize(horizontal: false, vertical: true)

            HStack {
                Button("Skip tour") { tour.skip() }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.85))
                    .frame(minWidth: 44, minHeight: 44)

                Spacer()

                Button(tour.isLastStep ? "Got it" : "Next") { tour.advance() }
                    .font(.headline)
                    .frame(minWidth: 88, minHeight: 44)
                    .buttonStyle(.borderedProminent)
            }
        }
        .padding(16)
        .frame(width: width, alignment: .leading)
        .background(Color.black.opacity(0.92), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.white.opacity(0.18), lineWidth: 1)
        )
        .accessibilityElement(children: .contain)
    }
}

#Preview {
    ZStack {
        Color.green.opacity(0.3)
        VentureMapTourOverlay(anchors: [
            .logButton: CGRect(x: 16, y: 640, width: 300, height: 54),
            .reachCard: CGRect(x: 12, y: 710, width: 366, height: 110),
            .tabBar: CGRect(x: 16, y: 780, width: 360, height: 62),
        ])
    }
}


/// Live checklist for the guided first Log outreach. Pure values so
/// the checks are unit-tested without UI: each item checks itself as
/// the user completes that input, and the form can only finish when
/// every item is checked.
struct GuidedFirstLogChecklist: Equatable {
    var hasEventName = false
    var hasPlace = false
    var hasPeopleReached = false
    var hasPointOfContact = false

    var items: [(title: String, isDone: Bool)] {
        [
            ("Name the event", hasEventName),
            ("Add where it happened", hasPlace),
            ("Enter how many people you reached", hasPeopleReached),
            ("Add a point of contact", hasPointOfContact),
        ]
    }

    var completedCount: Int { items.filter(\.isDone).count }
    var isComplete: Bool { completedCount == items.count }
    /// Index of the first unchecked item, the "do this now" row.
    var currentIndex: Int? { items.firstIndex { !$0.isDone } }
}
