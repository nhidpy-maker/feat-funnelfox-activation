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
        ZStack {
            LinearGradient(
                colors: [Color.white, Color(white: 0.95)],
                startPoint: .top, endPoint: .bottom
            ).ignoresSafeArea()

            VStack(spacing: 14) {
                Spacer().frame(height: 24)

                Text(spec.subtitle)
                    .font(AppTheme.Font.body(15))
                    .foregroundStyle(Color(white: 0.45))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
                    .opacity(revealed ? 1 : 0)

                Text(spec.title)
                    .font(AppTheme.Font.display(28, .bold))
                    .foregroundStyle(.black)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)
                    .opacity(revealed ? 1 : 0)

                LoadingPhaseCard(
                    phases: phases,
                    phaseStates: phaseStates,
                    pathProgress: pathProgress
                )
                .aspectRatio(0.82, contentMode: .fit)
                .padding(.horizontal, 22)
                .padding(.top, 6)
                .opacity(revealed ? 1 : 0)

                if let onRetry {
                    VStack(spacing: 10) {
                        Text("Couldn't generate your plan. Tap to try again.")
                            .font(AppTheme.Font.body(14, .medium))
                            .foregroundStyle(Color(hex: 0xD64545))
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 32)
                        OnboardingCTAButton("Retry") { onRetry() }
                            .padding(.horizontal, 24)
                    }
                    .padding(.top, 8)
                }

                Spacer(minLength: 16)
            }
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

    /// Drives the entire phase-completion sequence on first mount. The
    /// timing budget is taken from `spec.minDurationMs` (with a 2.4s
    /// floor) so the animation reads at the same cadence whether RC bumps
    /// the value or not.
    private func runAnimation() async {
        try? await Task.sleep(nanoseconds: 60_000_000)
        withAnimation(.easeInOut(duration: 0.4)) { revealed = true }

        let totalMs = max(spec.minDurationMs / 2, spec.minDurationMs)
        // Phase budget: only 3 transitions are animated (1→2, 2→3, 3→4);
        // phase 4 enters its hourglass hold and waits on `phase4Complete`,
        // so dividing by 3 makes the visible animation consume the full
        // `totalMs` budget instead of under-running it by ~25%.
        let perPhase = totalMs / 3
        let activeMs = max(220, perPhase / 3)
        let snakeMs  = perPhase - activeMs

        // Phase 1 → active → completed
        try? await Task.sleep(for: .milliseconds(120))
        withAnimation(.easeInOut(duration: 0.25)) { phaseStates[0] = .activeRing }
        try? await Task.sleep(for: .milliseconds(activeMs))
        withAnimation(.easeInOut(duration: 0.35)) { phaseStates[0] = .completed }

        // Snake → phase 2
        withAnimation(.easeInOut(duration: Double(snakeMs) / 1000)) { pathProgress = 1.0 / 3 }
        try? await Task.sleep(for: .milliseconds(snakeMs))

        // Phase 2 → active → completed
        withAnimation(.easeInOut(duration: 0.25)) { phaseStates[1] = .activeRing }
        try? await Task.sleep(for: .milliseconds(activeMs))
        withAnimation(.easeInOut(duration: 0.35)) { phaseStates[1] = .completed }

        // Snake → phase 3
        withAnimation(.easeInOut(duration: Double(snakeMs) / 1000)) { pathProgress = 2.0 / 3 }
        try? await Task.sleep(for: .milliseconds(snakeMs))

        // Phase 3 → active SPINNER → completed
        withAnimation(.easeInOut(duration: 0.25)) { phaseStates[2] = .activeSpinner }
        try? await Task.sleep(for: .milliseconds(activeMs))
        withAnimation(.easeInOut(duration: 0.35)) { phaseStates[2] = .completed }

        // Snake → phase 4
        withAnimation(.easeInOut(duration: Double(snakeMs) / 1000)) { pathProgress = 1.0 }
        try? await Task.sleep(for: .milliseconds(snakeMs))

        // Phase 4 → active HOURGLASS. Holds until parent flips phase4Complete.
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
    let pathProgress: CGFloat

    var body: some View {
        GeometryReader { geo in
            let positions = milestonePositions(in: geo.size)
            ZStack {
                // Teal card backplate
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill(Color(hex: 0x2EC2BC))
                    .overlay(
                        RoundedRectangle(cornerRadius: 28, style: .continuous)
                            .stroke(Color.white.opacity(0.20), lineWidth: 1)
                    )

                // Three segments, each = straight line + quarter-circle elbow.
                // Background (full segment, dim) is always visible; the bright
                // foreground stroke trims as the snake advances.
                ForEach(0..<3, id: \.self) { idx in
                    let segmentProgress = progress(forSegment: idx)
                    SegmentShape(from: positions[idx], to: positions[idx + 1])
                        .stroke(
                            Color.white.opacity(0.18),
                            style: StrokeStyle(lineWidth: 2.5, lineCap: .round, dash: [7, 7])
                        )
                    SegmentShape(from: positions[idx], to: positions[idx + 1])
                        .trim(from: 0, to: segmentProgress)
                        .stroke(
                            Color.white.opacity(0.85),
                            style: StrokeStyle(lineWidth: 2.5, lineCap: .round, dash: [7, 7])
                        )
                }

                // Milestones
                ForEach(0..<4, id: \.self) { idx in
                    MilestoneIcon(state: phaseStates[idx])
                    .position(positions[idx])

                    Text(phases[idx])
                        .font(AppTheme.Font.body(13, .semibold))
                        .foregroundStyle(textColor(for: phaseStates[idx]))
                        .multilineTextAlignment(textAlignment(for: idx))
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(width: 130, alignment: textFrameAlignment(for: idx))
                        .position(labelPosition(for: idx, in: geo.size, milestone: positions[idx]))
                }
            }
        }
    }

    /// Maps the global 0..1 `pathProgress` to a per-segment 0..1 progress
    /// for segment `idx`. With 3 segments, segment 0 finishes at 1/3,
    /// segment 1 at 2/3, segment 2 at 1.0.
    private func progress(forSegment idx: Int) -> CGFloat {
        let perSegment: CGFloat = 1.0 / 3.0
        let segmentStart = CGFloat(idx) * perSegment
        return min(1, max(0, (pathProgress - segmentStart) / perSegment))
    }

    /// Zig-zag positions inside the card, expressed as fractions of card size.
    /// Approximated from the Figma reference; tune if Marketing reshoots.
    private func milestonePositions(in size: CGSize) -> [CGPoint] {
        [
            CGPoint(x: size.width * 0.18, y: size.height * 0.14),  // phase 1 — top-left
            CGPoint(x: size.width * 0.82, y: size.height * 0.36),  // phase 2 — mid-right
            CGPoint(x: size.width * 0.18, y: size.height * 0.60),  // phase 3 — mid-left
            CGPoint(x: size.width * 0.82, y: size.height * 0.84)   // phase 4 — bottom-right
        ]
    }

    /// Label sits below-and-toward-center from the icon so it doesn't
    /// crowd the card's edges.
    private func labelPosition(for idx: Int, in size: CGSize, milestone: CGPoint) -> CGPoint {
        let horizontalShift: CGFloat = (idx % 2 == 0) ? 78 : -78
        return CGPoint(x: milestone.x + horizontalShift, y: milestone.y + 22)
    }

    private func textAlignment(for idx: Int) -> TextAlignment {
        idx % 2 == 0 ? .leading : .trailing
    }

    private func textFrameAlignment(for idx: Int) -> Alignment {
        idx % 2 == 0 ? .leading : .trailing
    }

    private func textColor(for state: MilestoneState) -> Color {
        switch state {
        case .completed:                                return Color.white.opacity(0.75)
        case .activeRing, .activeSpinner, .activeHourglass: return Color.white
        case .pending:                                  return Color.white.opacity(0.55)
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

/// Renders one connection between consecutive milestones as a horizontal
/// line followed by a 180° half-circle. The line runs at `from.y` from
/// `from.x` to `to.x` (i.e. straight across the card). The arc is a
/// vertical-diameter semicircle from `(to.x, from.y)` down to
/// `(to.x, to.y)`, bulging away from the line of travel — right when the
/// path is heading right, left when it's heading left.
///
/// Geometry:
///   radius = |to.y - from.y| / 2
///   center = (to.x, midY)
///   start  = (to.x, from.y)   ← top of the semicircle
///   end    = (to.x, to.y)     ← bottom of the semicircle
private struct SegmentShape: Shape {
    let from: CGPoint
    let to: CGPoint

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let goingRight = to.x > from.x
        let radius = abs(to.y - from.y) / 2
        let arcStart = CGPoint(x: to.x, y: from.y)
        let center = CGPoint(x: to.x, y: (from.y + to.y) / 2)

        path.move(to: from)
        path.addLine(to: arcStart)

        // 180° arc from top-of-center (-90°) to bottom-of-center (90°).
        // SwiftUI Path uses Y-down coordinates: `clockwise: false` sweeps
        // through 0° (right of center) — the arc bulges right.
        // `clockwise: true` sweeps through 180° (left) — bulges left.
        path.addArc(
            center: center,
            radius: radius,
            startAngle: .degrees(-90),
            endAngle: .degrees(90),
            clockwise: !goingRight
        )
        return path
    }
}
