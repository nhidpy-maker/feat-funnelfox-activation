// EnglishTutor/Onboarding/OnboardingMotion.swift
import SwiftUI

// MARK: - Onboarding motion cheatsheet (extracted from Home / Explore / Report)
//
// Spring vocabulary used elsewhere in the app. Mirrored here so onboarding
// feels like the same product, not a separate skin.
//
//   • Entry spring (cards/sections fade-up from below, target card pop):
//       .spring(response: 0.55, dampingFraction: 0.85)
//     Source: ReportView.section() and HomeView's targetCard entrance
//     (HomeView.swift L143/L448 — though Home actually uses 0.55 / 0.55
//     for the deliberately bouncier target-card pop; we use the calmer
//     0.55 / 0.85 from ReportView as the workhorse so question screens
//     don't read as twitchy).
//
//   • Snappier press / interactive spring (button press, drag cards):
//       .spring(response: 0.32, dampingFraction: 0.85)
//     Source: ExploreView's "spring back to zero" on cancelled swipe
//     (ExploreView.swift L187).
//
//   • Selection pulse on cards (radio-like spring):
//       .spring(response: 0.30, dampingFraction: 0.55)
//     Source: HomeView's lesson-pop entry (HomeView.swift L848, the
//     `revealedCount` increments — a slightly bouncier spring picked so
//     selection feels intentional, not stiff).
//
//   • Stagger interval:
//       ~30-50ms between siblings, with a hard cap of ~8 staggered
//       items so longer lists don't drag.
//     Source: ExploreView staggers 30ms / card (L416), ReportView
//     staggers 40ms / section (L191), HomeView path 60ms / lesson
//     (L845). 40ms is the median we use.
//
//   • Screen transition (forward = slide-in from right + fade,
//     reverse direction on back):
//       .asymmetric(insertion: move(.trailing) + opacity,
//                   removal:   move(.leading)  + opacity)
//     iOS provides this via `.transition(...)` driven by an animation
//     keyed on the screen id. Spring driver mirrors entrySpring.
//
//   • Overscroll math: read from `ScrollGeometry.visibleRect` —
//     NEVER from PreferenceKey. Top: `max(0, -insetTop - offsetY)`.
//     Bottom: `max(0, visibleRect.maxY - contentH)`.
//     Source: HomeView.swift L226-232 + ExploreView.swift L137-148 +
//     ReportView.swift L119-128 (memory note project_lingorbi_animations).
//
// Total stagger window must stay under ~400ms so users aren't kept
// waiting. With 40ms interval that's 10 items max; we cap stagger at
// 8 (any item past 8 just animates at the last stagger slot).

enum OnboardingMotion {

    /// Standard spring used by Home target-card / Report sections /
    /// Explore drag-cancel. The "default" onboarding animation.
    static let entrySpring: Animation =
        .spring(response: 0.55, dampingFraction: 0.85)

    /// Snappier spring used for button-press scale-down/up. Borrowed
    /// from ExploreView's drag-cancel snap (L187).
    static let pressSpring: Animation =
        .spring(response: 0.32, dampingFraction: 0.85)

    /// Selection pulse — a touch bouncier so the tapped card feels
    /// alive. Sourced from HomeView's lesson-pop (L848).
    static let selectionPulse: Animation =
        .spring(response: 0.30, dampingFraction: 0.55)

    /// Cross-screen transition for `OnboardingEngineView`. Originally
    /// this was a horizontal slide (move(edge: .trailing/.leading)
    /// combined with opacity). Per user feedback, the text + Continue
    /// button on each screen should only move VERTICALLY between
    /// screens — never horizontally. So the screen-level transition is
    /// now opacity-only.
    ///
    /// Renderers that DO want horizontal motion on a specific element
    /// (e.g. StoryRenderer's hero artwork / background) attach their
    /// own `.transition(.move(edge:).combined(with: .opacity))` to that
    /// subview directly. The parent identity-transition lets child
    /// transitions take effect.
    ///
    /// The host applies `.animation(entrySpring, value: id)` so this
    /// transition is driven by entrySpring, not the default `easeInOut`.
    static let screenTransitionForward: AnyTransition = .opacity

    static let screenTransitionBackward: AnyTransition = .opacity

    /// Horizontal slide for elements that explicitly opt into the
    /// old "screen scrolls left-to-right" feel — e.g. StoryRenderer's
    /// hero. Forward direction: new content slides in from the
    /// trailing edge, old slides out leading.
    static let horizontalSlideForward: AnyTransition = .asymmetric(
        insertion: .move(edge: .trailing).combined(with: .opacity),
        removal:   .move(edge: .leading) .combined(with: .opacity)
    )

    static let horizontalSlideBackward: AnyTransition = .asymmetric(
        insertion: .move(edge: .leading) .combined(with: .opacity),
        removal:   .move(edge: .trailing).combined(with: .opacity)
    )

    /// Per-index stagger delay, capped at 8 items so total never
    /// exceeds ~320ms. Anything past `stagger(for: 7)` returns the
    /// same delay as item 7.
    static func stagger(for index: Int, step: Double = 0.04) -> Double {
        Double(min(index, 7)) * step
    }
}

// MARK: - PillFlowLayout (multi-select topic picker on q06)

/// Wraps children left-to-right and tops them up onto a new row when
/// the current row is full. Items keep their intrinsic width so the
/// "Cooking" pill stays narrower than the "Social Media" pill instead
/// of forcing a rigid grid. Used by `GridTilesRenderer` in multi-
/// select mode (max_selections > 1).
struct PillFlowLayout: Layout {
    var hSpacing: CGFloat = 8
    var vSpacing: CGFloat = 10

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? .infinity
        let result = layout(in: width, subviews: subviews)
        return CGSize(width: width.isFinite ? width : result.maxX, height: result.maxY)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = layout(in: bounds.width, subviews: subviews)
        for (index, placement) in result.placements.enumerated() {
            subviews[index].place(
                at: CGPoint(x: bounds.minX + placement.x, y: bounds.minY + placement.y),
                anchor: .topLeading,
                proposal: ProposedViewSize(width: placement.width, height: placement.height)
            )
        }
    }

    private struct Placement {
        let x: CGFloat; let y: CGFloat; let width: CGFloat; let height: CGFloat
    }

    private func layout(in width: CGFloat, subviews: Subviews) -> (placements: [Placement], maxX: CGFloat, maxY: CGFloat) {
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        var maxX: CGFloat = 0
        var placements: [Placement] = []
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > width && x > 0 {
                x = 0
                y += rowHeight + vSpacing
                rowHeight = 0
            }
            placements.append(Placement(x: x, y: y, width: size.width, height: size.height))
            x += size.width + hSpacing
            maxX = max(maxX, x - hSpacing)
            rowHeight = max(rowHeight, size.height)
        }
        return (placements, maxX, y + rowHeight)
    }
}

// MARK: - PressableScaleStyle

/// Button style that scales the label to ~0.96 on press, springing
/// back via `OnboardingMotion.pressSpring`. Used by
/// `OnboardingCTAButton` so every CTA in onboarding shares the same
/// tactile feedback as Explore's CategoryCard / cancel-swipe affordance.
struct PressableScaleStyle: ButtonStyle {
    var pressedScale: CGFloat = 0.96

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? pressedScale : 1.0)
            .animation(OnboardingMotion.pressSpring, value: configuration.isPressed)
    }
}

// MARK: - Mochi overscroll modifier (visibleRect-based)

/// `ScrollGeometry.visibleRect` snapshot wrapper used by the onboarding
/// question lists that opt into mochi overscroll. The two derived
/// values match the proven recipe from Home/Explore/Report:
///   • topOverscroll    = max(0, -insetTop - offsetY)
///   • bottomOverscroll = max(0, visibleRect.maxY - contentH)
///
/// Anchor strength matches the rest of the app (0.7) so the rubber
/// band reads at the same magnitude as the Home learning path.
struct OnboardingScrollSnapshot: Equatable {
    let offsetY: CGFloat
    let contentH: CGFloat
    let visibleMaxY: CGFloat
    let insetTop: CGFloat
    /// ScrollView's own frame height — stable through bounces,
    /// unlike `visibleMaxY` which grows as the user pulls past the
    /// content edges. Used to decide whether the content actually
    /// overflows the scroll viewport.
    let containerH: CGFloat
}

extension View {
    /// Tracks scroll geometry and exposes `top` and `bottom` overscroll
    /// magnitudes. Callers wire them into per-row Y offsets via the
    /// same cubic-anchor formula HomeView / ExploreView / ReportView
    /// use, so the stretch reads uniform across the app.
    @ViewBuilder
    func onOnboardingScroll(
        top: Binding<CGFloat>,
        bottom: Binding<CGFloat>
    ) -> some View {
        if #available(iOS 18.0, *) {
            self.onOnboardingScrollIOS18(top: top, bottom: bottom)
        } else {
            self
        }
    }
}

@available(iOS 18.0, *)
private extension View {
    func onOnboardingScrollIOS18(
        top: Binding<CGFloat>,
        bottom: Binding<CGFloat>
    ) -> some View {
        self.onScrollGeometryChange(for: OnboardingScrollSnapshot.self) { geo in
            OnboardingScrollSnapshot(
                offsetY: geo.contentOffset.y,
                contentH: geo.contentSize.height,
                visibleMaxY: geo.visibleRect.maxY,
                insetTop: geo.contentInsets.top,
                containerH: geo.containerSize.height
            )
        } action: { _, snap in
            // Compare against the ScrollView's own frame height
            // (containerH), not the visible rect — visibleMaxY grows
            // as the user pulls past the content edges, which would
            // flip `contentOverflows` to false at the exact moment
            // the bounce elastic should fire. containerH stays put.
            //
            // Without this gate, short lists (Q2 gender, 3 options)
            // see a permanent phantom bottom-overscroll equal to the
            // slack height (~140pt), which the per-row mochi math
            // pushes the bottom row down by — leaving a huge gap
            // between rows. With it, elastic only fires when content
            // genuinely exceeds the viewport AND the user has pulled
            // past the bottom.
            let contentOverflows = snap.contentH > snap.containerH + 0.5
            top.wrappedValue    = max(0, -snap.insetTop - snap.offsetY)
            bottom.wrappedValue = contentOverflows
                ? max(0, snap.visibleMaxY - snap.contentH)
                : 0
        }
    }
}

/// Per-row Y offset for the anchored mochi stretch. Identical shape
/// to HomeView.LearningPath / ExploreView.elasticOffsetY / ReportView
/// .elasticOffsetY (cubic decay, 0.7 anchor strength).
enum OnboardingElastic {
    static let anchorStrength: CGFloat = 0.7

    static func offsetY(
        index: Int, total: Int,
        overscrollTop: CGFloat, overscrollBottom: CGFloat
    ) -> CGFloat {
        let n = CGFloat(max(1, total - 1))
        let topAnchor    = pow((n - CGFloat(index)) / n, 3)
        let bottomAnchor = pow(CGFloat(index)        / n, 3)
        let topShift    = -overscrollTop    * topAnchor    * anchorStrength
        let bottomShift =  overscrollBottom * bottomAnchor * anchorStrength
        return topShift + bottomShift
    }
}
