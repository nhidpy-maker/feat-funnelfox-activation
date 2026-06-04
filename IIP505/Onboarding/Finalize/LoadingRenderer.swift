// EnglishTutor/Onboarding/Finalize/LoadingRenderer.swift
import SwiftUI

/// "Designing your personal learning path…" loading screen.
///
/// Layout (top → bottom):
///   • Light header with subtitle + bold title.
///   • Teal card containing four milestone nodes laid out in a zig-zag,
///     connected by a dashed S-curve path that draws progressively.
///   • Optional retry CTA when the parent passes `onRetry`.
///
/// Animation:
///   • Phases 1 → 4 each get a brief "active" moment before completing.
///   • Phase 3's active state is a spinner (the in-progress indicator).
///   • Phase 4's active state is a rotating hourglass that holds until
///     the parent flips `phase4Complete` to true (API success). At that
///     point phase 4 flips to a green check.
///   • The dashed path "snakes forward" — each completed milestone
///     extends the drawn portion of the path.
///   • On retry, the parent re-mounts this view via `.id(attemptId)` so
///     all internal state resets and the animation replays from phase 1.
struct LoadingRenderer: View {
    let spec: LoadingSpec
    let phase4Complete: Bool
    let onRetry: (() -> Void)?

    init(spec: LoadingSpec, phase4Complete: Bool = false, onRetry: (() -> Void)? = nil) {
        self.spec = spec
        self.phase4Complete = phase4Complete
        self.onRetry = onRetry
    }

    /// Hardcoded phase labels — tied to the milestone visuals, not editable
    /// from Remote Config. RC controls the screen's title/subtitle only.
    private let phases: [String] = [
        "Analyzing your goals\nand interests",
        "Evaluating your current\nlevel",
        "Building personalized\nscenarios…",
        "Finalizing your daily\nschedule…"
    ]

    @State private var phaseStates: [MilestoneState] = .init(repeating: .pending, count: 4)
    @State private var pathProgress: CGFloat = 0
    @State private var revealed: Bool = false

    var body: some View {
        VStack(spacing: 0) {
            Text(spec.subtitle)
                .font(AppFont.custom(size: 20, weight: .regular, relativeTo: .subheadline))
                .foregroundStyle(Color(hex: "CECECE"))
                .multilineTextAlignment(.center)
                .opacity(revealed ? 1 : 0)

            Text(spec.title)
                .font(AppFont.custom(size: 28, weight: .bold, relativeTo: .headline))
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
                .padding(.top, 12)
                .opacity(revealed ? 1 : 0)

            LoadingPhaseCard(
                phases: phases,
                phaseStates: phaseStates,
                pathProgress: pathProgress
            )
            .padding(.top, 75)
            .opacity(revealed ? 1 : 0)

            if let onRetry {
                VStack(spacing: 10) {
                    Text("Couldn't generate your plan. Tap to try again.")
                        .font(AppTheme.Font.body(14, .medium))
                        .foregroundStyle(Color(hex: 0xD64545))
                        .multilineTextAlignment(.center)
                    OnboardingCTAButton("Retry") { onRetry() }
                }
                .padding(.top, 8)
            }

            Spacer(minLength: 16)
        }
        .padding(.horizontal, 24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background {
            Image("img_loading_renderer_bg")
                .resizable()
                .scaledToFill()
                .ignoresSafeArea()
        }
        .overlay {
            Image("img_loading_renderer_hand")
                .resizable()
                .scaledToFill()
                .ignoresSafeArea()
                .allowsHitTesting(false)
        }
        .task { await runAnimation() }
        .onChange(of: phase4Complete) { _, isDone in
            guard isDone else { return }
            withAnimation(.easeInOut(duration: 0.4)) {
                // Phase 4 flips to green. If the animation hadn't reached
                // earlier phases yet (unusually fast API), force-complete
                // them all so the green-check cascade still reads coherently.
                for i in 0..<4 { phaseStates[i] = .completed }
                pathProgress = 1.0
            }
        }
    }

    /// Drives the phase-completion sequence on first mount. Each segment's
    /// "snake" stage animates `pathProgress` past that segment's slice
    /// (1/3 per segment). The card uses `pathProgress` to trim its blue
    /// overlay; once the trim hits 1 for a segment, the destination phase
    /// completes and the overlay flips to green via `phaseStates`.
    private func runAnimation() async {
        try? await Task.sleep(nanoseconds: 60_000_000)
        withAnimation(.easeInOut(duration: 0.4)) { revealed = true }

        let totalMs = max(4000, 10000)
        let perPhase = totalMs / 3
        let activeMs = max(220, perPhase / 3)
        let snakeMs  = perPhase - activeMs

        // Phase 1 → active → completed
        try? await Task.sleep(for: .milliseconds(120))
        withAnimation(.easeInOut(duration: 0.25)) { phaseStates[0] = .activeRing }
        try? await Task.sleep(for: .milliseconds(activeMs))
        withAnimation(.easeInOut(duration: 0.35)) { phaseStates[0] = .completed }

        // Snake → phase 2 (segment 0 draws in blue)
        withAnimation(.easeInOut(duration: Double(snakeMs) / 1000)) { pathProgress = 1.0 / 3 }
        try? await Task.sleep(for: .milliseconds(snakeMs))

        // Phase 2 → active → completed (segment 0 turns green)
        withAnimation(.easeInOut(duration: 0.25)) { phaseStates[1] = .activeRing }
        try? await Task.sleep(for: .milliseconds(activeMs))
        withAnimation(.easeInOut(duration: 0.35)) { phaseStates[1] = .completed }

        // Snake → phase 3 (segment 1 draws in blue)
        withAnimation(.easeInOut(duration: Double(snakeMs) / 1000)) { pathProgress = 2.0 / 3 }
        try? await Task.sleep(for: .milliseconds(snakeMs))

        // Phase 3 → active SPINNER → completed (segment 1 turns green)
        withAnimation(.easeInOut(duration: 0.25)) { phaseStates[2] = .activeSpinner }
        try? await Task.sleep(for: .milliseconds(activeMs))
        withAnimation(.easeInOut(duration: 0.35)) { phaseStates[2] = .completed }

        // Snake → phase 4 (segment 2 draws in blue)
        withAnimation(.easeInOut(duration: Double(snakeMs) / 1000)) { pathProgress = 1.0 }
        try? await Task.sleep(for: .milliseconds(snakeMs))

        // Phase 4 → active HOURGLASS. Segment 2 holds in blue until the
        // parent flips phase4Complete (which sets phaseStates[3] = .completed
        // and turns segment 2 green via the .onChange handler).
        withAnimation(.easeInOut(duration: 0.25)) { phaseStates[3] = .activeHourglass }
    }
}

// MARK: - Milestone state

enum MilestoneState {
    case pending
    case activeRing
    case activeSpinner
    case activeHourglass
    case completed
}

// MARK: - The teal card with the dashed path + 4 milestone nodes

private struct LoadingPhaseCard: View {
    let phases: [String]
    let phaseStates: [MilestoneState]
    /// Global 0..1 "snake" progress driven by the parent. Each segment's
    /// trim is derived from this value via `segmentProgress(forSegment:)`.
    let pathProgress: CGFloat

    // MARK: Tuning knobs (orthogonal — change one at a time)

    /// Single source of truth for the curve. Drives nodeSpacing, card height,
    /// and milestone X positions so they all move together.
    private let arcRadius: CGFloat = 50
    /// Gap between the arc's outermost point and the card edge.
    private let edgePadding: CGFloat = 24
    /// Top/bottom breathing room so dash caps don't clip at the card edge.
    private let edgeInset: CGFloat = 36
    /// Extra empty space at the bottom of the ZStack (and the backplate
    /// that fills it), past the last milestone's label. Tune for visual
    /// breathing room without disturbing milestone positions.
    private let bottomExtraSpace: CGFloat = 40

    // Label placement
    private let labelHorizontalShift: CGFloat = 80
    private let labelVerticalOffset: CGFloat = 32
    private let labelWidth: CGFloat = 170

    // Dashed-stroke style
    private let dashLength: CGFloat = 7
    private let dashGap: CGFloat = 7
    private let dashThickness: CGFloat = 2.5

    // Segment layer colors. White = always-visible base; blue = ongoing
    // overlay being drawn in by trim; green = completed overlay (full).
    // Color transitions animate because parent wraps `phaseStates`
    // mutations in withAnimation.
    private let pathPendingColor = Color.white
    private let pathOngoingColor = Color(hex: "56AAE4")
    private let pathDoneColor    = Color(hex: "14FFA9")

    // MARK: Derived

    /// Vertical distance between consecutive milestones. Equal to the arc's
    /// diameter so the half-circle exactly spans one row.
    private var nodeSpacing: CGFloat { 2 * arcRadius }
    private var segmentCount: Int { phases.count - 1 }
    /// Total card height. Derived — never hand-tuned. Drop `.aspectRatio(...)`
    /// on the call site; the card sizes itself from arcRadius. The trailing
    /// `bottomExtraSpace` keeps the last milestone's label from hugging the
    /// bottom edge.
    private var cardHeight: CGFloat {
        CGFloat(segmentCount) * nodeSpacing + 2 * edgeInset + bottomExtraSpace
    }

    var body: some View {
        GeometryReader { geo in
            let positions = milestonePositions(in: geo.size.width)
            ZStack {
                cardBackplate

                // Two layers per segment:
                //   1. White base — full length, always visible. Marks the
                //      route even before the snake has reached it.
                //   2. Colored overlay — trimmed to per-segment progress.
                //      Blue while the snake is drawing it (or paused mid-
                //      transit), green once the destination phase has
                //      completed.
                ForEach(0..<segmentCount, id: \.self) { idx in
                    let shape = SegmentShape(
                        from: positions[idx],
                        to: positions[idx + 1],
                        arcRadius: arcRadius
                    )
                    let dashStyle = StrokeStyle(
                        lineWidth: dashThickness,
                        lineCap: .round,
                        dash: [dashLength, dashGap]
                    )

                    shape.stroke(pathPendingColor, style: dashStyle)

                    shape
                        .trim(from: 0, to: segmentProgress(forSegment: idx))
                        .stroke(overlayColor(forSegment: idx), style: dashStyle)
                }

                // Milestones + labels
                ForEach(0..<phases.count, id: \.self) { idx in
                    MilestoneIcon(state: phaseStates[idx])
                        .position(positions[idx])

                    Text(phases[idx])
                        .font(AppTheme.Font.body(14, .medium))
                        .foregroundStyle(textColor(for: phaseStates[idx]))
                        .multilineTextAlignment(textAlignment(for: idx))
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(width: labelWidth, alignment: textFrameAlignment(for: idx))
                        .position(labelPosition(for: idx, milestone: positions[idx]))
                }
            }
        }
        .frame(height: cardHeight)
    }

    private var cardBackplate: some View {
        RoundedRectangle(cornerRadius: 28, style: .continuous)
            .fill(Color(hex: "034549")).opacity(0.6)
            .overlay(
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            stops: [
                                .init(color: Color(hex: "82F1F8"), location: 0.0),
                                .init(color: Color(hex: "82F1F8").opacity(0), location: 0.5),
                                .init(color: Color(hex: "82F1F8").opacity(0.5), location: 1.0),
                            ],
                            startPoint: UnitPoint(x: 0.2, y: 0),
                            endPoint: UnitPoint(x: 0.8, y: 1)
                        ),
                        lineWidth: 1.5
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .strokeBorder(Color(hex: "82F1F8"), lineWidth: 1.5)
            )
            .shadow(color: Color(hex: "82F1F8"), radius: 13)
    }

    // MARK: Geometry

    /// Edge-anchored: left milestones sit at `edgePadding + arcRadius`,
    /// right milestones mirror from the opposite edge. The arc's outermost
    /// bulge therefore stops exactly `edgePadding` from the card edge,
    /// regardless of card width.
    private func milestonePositions(in width: CGFloat) -> [CGPoint] {
        let leftX = edgePadding + arcRadius
        let rightX = width - edgePadding - arcRadius
        return (0..<phases.count).map { i in
            CGPoint(
                x: i.isMultiple(of: 2) ? leftX : rightX,
                y: edgeInset + CGFloat(i) * nodeSpacing
            )
        }
    }

    /// Maps the global 0..1 `pathProgress` to a per-segment 0..1 progress.
    /// With N segments, segment i fills as pathProgress sweeps from i/N to
    /// (i+1)/N.
    private func segmentProgress(forSegment idx: Int) -> CGFloat {
        let perSegment = 1.0 / CGFloat(segmentCount)
        let start = CGFloat(idx) * perSegment
        return min(1, max(0, (pathProgress - start) / perSegment))
    }

    /// Overlay color for a segment: green once the destination phase has
    /// completed, blue otherwise. The trim controls how much of this color
    /// is visible; the white base shows wherever the overlay hasn't reached.
    private func overlayColor(forSegment idx: Int) -> Color {
        if case .completed = phaseStates[idx + 1] {
            return pathDoneColor
        }
        return pathOngoingColor
    }

    private func labelPosition(for idx: Int, milestone: CGPoint) -> CGPoint {
        let shift: CGFloat = idx.isMultiple(of: 2) ? labelHorizontalShift : -labelHorizontalShift
        return CGPoint(x: milestone.x + shift, y: milestone.y + labelVerticalOffset)
    }

    private func textAlignment(for idx: Int) -> TextAlignment {
        idx.isMultiple(of: 2) ? .leading : .trailing
    }

    private func textFrameAlignment(for idx: Int) -> Alignment {
        idx.isMultiple(of: 2) ? .leading : .trailing
    }

    private func textColor(for state: MilestoneState) -> Color {
        switch state {
        case .completed: return pathDoneColor
        case .activeRing, .activeSpinner, .activeHourglass: return pathOngoingColor
        case .pending: return pathPendingColor
        }
    }
}

// MARK: - The milestone icon (changes with state)

private struct MilestoneIcon: View {
    let state: MilestoneState

    var body: some View {
        ZStack {
            switch state {
            case .pending:
                Circle()
                    .stroke(Color.white.opacity(0.45), lineWidth: 2)
                    .frame(width: 28, height: 28)
            case .activeRing:
                ZStack {
                    Circle().stroke(Color.white, lineWidth: 2)
                    Circle().fill(Color.white).frame(width: 9, height: 9)
                }
                .frame(width: 28, height: 28)
            case .activeSpinner:
                ProgressView()
                    .progressViewStyle(.circular)
                    .tint(.white)
                    .frame(width: 28, height: 28)
            case .activeHourglass:
                RotatingHourglass()
            case .completed:
                ZStack {
                    Circle().fill(Color(hex: 0x4FD89A))
                    Image(systemName: "checkmark")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(.white)
                }
                .frame(width: 28, height: 28)
                .transition(.scale.combined(with: .opacity))
            }
        }
        .animation(.easeInOut(duration: 0.3), value: state)
    }
}

/// Self-contained rotating hourglass. Lives inside its own view so the
/// parent's `.animation(value: state)` modifier can't override the
/// rotation, and the rotation starts on mount (not before the icon
/// exists on screen).
private struct RotatingHourglass: View {
    @State private var rotation: Double = 0

    var body: some View {
        Image(systemName: "hourglass")
            .font(.system(size: 22, weight: .regular))
            .foregroundStyle(.white)
            .rotationEffect(.degrees(rotation))
            .frame(width: 28, height: 28)
            .onAppear {
                withAnimation(.linear(duration: 1.8).repeatForever(autoreverses: false)) {
                    rotation = 360
                }
            }
    }
}

// MARK: - One segment between two milestones (straight + half-circle)

/// Horizontal line from `from` to `(to.x, from.y)`, then a 180° half-circle
/// down to `to`. The arc bulges right when heading right, left when heading
/// left. `arcRadius` is passed in explicitly so it's decoupled from the
/// vertical distance between milestones — change one without disturbing
/// the other.
///
/// Precondition: `|to.y - from.y| == 2 * arcRadius` (caller guarantees this
/// by deriving milestone Y spacing from arcRadius).
private struct SegmentShape: Shape {
    let from: CGPoint
    let to: CGPoint
    let arcRadius: CGFloat

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let goingRight = to.x > from.x
        let arcStart = CGPoint(x: to.x, y: from.y)
        let center = CGPoint(x: to.x, y: from.y + arcRadius)

        path.move(to: from)
        path.addLine(to: arcStart)

        // SwiftUI Path uses Y-down coords. `clockwise: false` sweeps through
        // 0° (right of center) — arc bulges right. `clockwise: true` sweeps
        // through 180° (left) — arc bulges left.
        path.addArc(
            center: center,
            radius: arcRadius,
            startAngle: .degrees(-90),
            endAngle: .degrees(90),
            clockwise: !goingRight
        )
        return path
    }
}
