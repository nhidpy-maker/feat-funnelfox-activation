import SwiftUI

/// Onboarding-side preview of the user's generated learning path.
/// Visually mirrors the home tab's `LearningPathView` (arc + connector
/// serpentine, edge-anchored, draw-in + marching dashes) but the data
/// model and interaction are different enough to warrant a dedicated
/// component:
///   - All lessons share one state (preview — nothing's started yet),
///     so there's no per-node colouring or icon.
///   - Each node's button background is an image (`backgroundScenario`).
///   - Nodes are non-interactive.
///   - Checkpoints from the path response render as `CheckPoint` bubbles
///     at the endpoint of `atLesson`'s arc.
struct OnboardingLearningPathView: View {
    let lessons: [LearningPathLesson]
    let checkpoints: [LearningPathCheckpoint]
    /// CEFR of the user's starting level (e.g. "A1"). Drives the green
    /// "Starting point" pill above the serpentine.
    let currentCefr: String
    /// CEFR of the user's target level (e.g. "B2"). Drives the orange
    /// "Target level" pill below the serpentine. Hidden if `nil`.
    let targetCefr: String?

    // MARK: - Geometry (mirrors LearningPathView)
    private let arcRadius: CGFloat = 80
    private var nodeSpacing: CGFloat { 2 * arcRadius }
    private let dashLength: CGFloat = 11
    private let dashGap: CGFloat = 17
    private let dashThick: CGFloat = 3
    private let jointGap: CGFloat = 6
    private let nodeSize: CGFloat = 80
    private let edgeInset: CGFloat = 8
    private let edgePadding: CGFloat = 16
    private var nodeOffsetFromArc: CGFloat { arcRadius * 0.1 }
    /// Must match `CheckPoint.pinSize` so the pin lines up with the connector.
    private let checkpointPinSize: CGFloat = 32
    /// Vertical space reserved at the top + bottom of the path frame for the
    /// Starting / Target pills. The pill sits centred in this strip; a
    /// straight dashed line bridges the pill's icon to the adjacent arc.
    private let cardRowHeight: CGFloat = 80
    /// Distance from a pill's leading (or trailing) edge to its icon centre
    /// — 16pt horizontal padding + 16pt icon radius. Used to align the
    /// pill's icon with the path's `arcCenterX`.
    private let pillIconOffset: CGFloat = 32
    /// Horizontal nudge applied to the Starting pill. Positive values push
    /// it to the right (away from arc 0's LEFT side).
    private let startingPillShift: CGFloat = 40
    /// Horizontal nudge applied to the Target pill. Positive values push
    /// it to the right; pass a negative value to slide a right-anchored
    /// target pill toward the screen centre.
    private let targetPillShift: CGFloat = -40

    // MARK: - Animation state
    @State private var drawProgress: Double = 0
    @State private var dashPhase: CGFloat = 0
    @State private var isMarching: Bool = false
    /// Number of lesson nodes that have popped in. Drives the staggered
    /// pop-in for both the nodes (`isRevealed = index < revealedCount`)
    /// and their associated checkpoints (deferred so a checkpoint never
    /// renders before its lesson).
    @State private var revealedCount: Int = 0
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        let lessonsAreaHeight =
            CGFloat(lessons.count) * nodeSpacing + 2 * edgeInset
        let pathTotalHeight = cardRowHeight + lessonsAreaHeight + cardRowHeight
        return GeometryReader { geo in
            let width = geo.size.width
            let lastIsLeft = (lessons.count - 1).isMultiple(of: 2)
            ZStack(alignment: .topLeading) {
                // Lessons' serpentine — arcs, connectors, labels, checkpoints
                // — shifted down by `cardRowHeight` so the Starting card row
                // sits above it.
                ZStack(alignment: .topLeading) {
                    dashedPath(width: width)
                    VStack(spacing: 0) {
                        ForEach(
                            Array(lessons.enumerated()),
                            id: \.element.lessonId
                        ) { index, lesson in
                            nodeRow(index: index, lesson: lesson)
                        }
                    }
                    .padding(.top, edgeInset)
                    checkpointOverlay(width: width)
                }
                .frame(width: width, height: lessonsAreaHeight)
                .offset(y: cardRowHeight)

                // Starting pill — row 0, icon at LEFT (matching lesson 0's
                // natural side). Pill is BOTTOM-anchored within its row so
                // its bottom edge sits right above arc 0's top point — no
                // straight dashed connector between them; the arc emerges
                // directly from beneath the card. `startingPillShift` lets
                // you nudge it horizontally without touching layout code.
                pillRow(
                    iconAtSide: .left,
                    verticalAnchor: .bottom,
                    width: width,
                    yTop: cardRowHeight / 2,
                    horizontalShift: startingPillShift,
                    pill: { startingPointPill }
                )

                // Target pill — bottom row, TOP-anchored so its top edge
                // sits directly below the last arc's bottom. When the last
                // arc ends on the RIGHT, flip the pill's icon to the right
                // so the icon stays adjacent to the arc.
                if let target = targetCefr, !target.isEmpty {
                    pillRow(
                        iconAtSide: lastIsLeft ? .left : .right,
                        verticalAnchor: .top,
                        width: width,
                        yTop: cardRowHeight / 2 + lessonsAreaHeight,
                        horizontalShift: targetPillShift,
                        pill: {
                            targetLevelPill(
                                targetCefr: target,
                                iconOnRight: !lastIsLeft
                            )
                        }
                    )
                }
            }
            .frame(width: width, height: pathTotalHeight)
        }
        .frame(height: pathTotalHeight)
        // The starting pill is offset by `yTop = cardRowHeight / 2`, which
        // leaves a `cardRowHeight / 2` empty strip at the top of the frame
        // (and a symmetric strip at the bottom). Negative vertical padding
        // shrinks the view's bounding box by that amount on both sides —
        // the parent sees a tighter view that starts at the pill row and
        // ends at the target pill, with no empty padding around it. The
        // `yTop` literal stays at `cardRowHeight / 2`.
        .padding(.vertical, -cardRowHeight)
        .task(id: lessons.map(\.lessonId)) {
            drawProgress = 0
            revealedCount = 0
            stopMarching()
            withAnimation(.easeOut(duration: 1.0)) { drawProgress = 1 }
            startMarching()
            // 60 ms-spaced spring reveals; checkpoints gated by `revealedCount`
            // light up alongside their lesson.
            for i in 0..<lessons.count {
                try? await Task.sleep(nanoseconds: 60_000_000)
                withAnimation(.spring(response: 0.35, dampingFraction: 0.55)) {
                    revealedCount = i + 1
                }
            }
        }
        .onChange(of: scenePhase) { _, phase in
            phase == .active ? startMarching() : stopMarching()
        }
        .onDisappear { stopMarching() }
    }

    /// Renders one of the bookend pills as a fixed-height row at the given
    /// `yTop`. The pill's icon aligns with the path's `arcCenterX` for the
    /// requested side, and the pill is bottom- or top-anchored within its
    /// row so it sits flush against the adjacent arc (no gap, no straight
    /// connector — the arc emerges directly from the card's edge).
    @ViewBuilder
    private func pillRow<P: View>(
        iconAtSide: Side,
        verticalAnchor: VerticalAnchor,
        width: CGFloat,
        yTop: CGFloat,
        horizontalShift: CGFloat = 0,
        @ViewBuilder pill: () -> P
    ) -> some View {
        let isLeft = iconAtSide == .left
        let iconX = arcCenterX(isLeft: isLeft, width: width)
        // Icon-side padding anchors the pill's icon at `iconX`. Opposite-side
        // padding is 0 — the pill hugs its content, so we anchor it to the
        // icon side via the frame's alignment and let the rest of the row
        // stay empty.
        let leadingPad: CGFloat =
            isLeft
            ? max(0, iconX - pillIconOffset)
            : 0
        let trailingPad: CGFloat =
            isLeft
            ? 0
            : max(0, width - iconX - pillIconOffset)
        let alignment: Alignment =
            verticalAnchor == .bottom
            ? (isLeft ? .bottomLeading : .bottomTrailing)
            : (isLeft ? .topLeading : .topTrailing)
        pill()
            .padding(.leading, leadingPad)
            .padding(.trailing, trailingPad)
            .frame(width: width, height: cardRowHeight, alignment: alignment)
            .offset(x: horizontalShift, y: yTop)
    }

    private enum Side { case left, right }
    private enum VerticalAnchor { case top, bottom }

    /// The lesson serpentine — used inside the body so that the
    /// dashed path and the lesson rows align under the same coordinate space.
    /// Kept as a separate computed property so the row-shifting in `body`
    /// stays readable.
    private var pathContent: some View {
        GeometryReader { geo in
            let width = geo.size.width
            ZStack(alignment: .topLeading) {
                dashedPath(width: width)
                VStack(spacing: 0) {
                    ForEach(Array(lessons.enumerated()), id: \.element.lessonId)
                    { index, lesson in
                        nodeRow(index: index, lesson: lesson)
                    }
                }
                .padding(.top, edgeInset)
                checkpointOverlay(width: width)
            }
        }
    }

    // MARK: - Per-lesson row

    @ViewBuilder
    private func nodeRow(index: Int, lesson: LearningPathLesson) -> some View {
        let isLeft = index.isMultiple(of: 2)
        let circlePadding =
            edgePadding + arcRadius - nodeOffsetFromArc - nodeSize / 2
        let isRevealed = index < revealedCount
        HStack(spacing: 20) {
            if isLeft {
                nodeButton(lesson: lesson)
                    .scaleEffect(isRevealed ? 1.0 : 0.3)
                    .opacity(isRevealed ? 1 : 0)
                    .offset(y: isRevealed ? 0 : 20)
                nodeLabel(lesson: lesson, alignment: .leading)
                    .opacity(isRevealed ? 1 : 0)
                    .offset(x: isRevealed ? 0 : -12, y: isRevealed ? 0 : 8)
            } else {
                nodeLabel(lesson: lesson, alignment: .trailing)
                    .opacity(isRevealed ? 1 : 0)
                    .offset(x: isRevealed ? 0 : 12, y: isRevealed ? 0 : 8)
                nodeButton(lesson: lesson)
                    .scaleEffect(isRevealed ? 1.0 : 0.3)
                    .opacity(isRevealed ? 1 : 0)
                    .offset(y: isRevealed ? 0 : 20)
            }
        }
        .padding(isLeft ? .leading : .trailing, circlePadding)
        .frame(maxWidth: .infinity, alignment: isLeft ? .leading : .trailing)
        .frame(height: nodeSpacing)
    }

    private func nodeButton(lesson: LearningPathLesson) -> some View {
        Group {
            if let urlString = lesson.backgroundScenario,
                let url = URL(string: urlString)
            {
                AsyncImage(url: url) { phase in
                    if case .success(let image) = phase {
                        image.resizable().aspectRatio(contentMode: .fill)
                    } else {
                        placeholderNode
                    }
                }
            } else {
                placeholderNode
            }
        }
        .frame(width: nodeSize, height: nodeSize)
        .clipShape(Circle())
        .overlay(
            Circle().strokeBorder(
                LinearGradient(
                    stops: [
                        .init(
                            color: .white.opacity(0.8),
                            location: 0.0
                        ),
                        .init(
                            color: .white.opacity(0.0),
                            location: 0.5
                        ),
                        .init(
                            color: .white.opacity(0.5),
                            location: 1.0
                        ),
                    ],
                    startPoint: UnitPoint(x: 0.2, y: 0),
                    endPoint: UnitPoint(x: 0.8, y: 1)
                ),
                lineWidth: 3
            )
        )
        .shadow(color: .black.opacity(0.15), radius: 8, x: 0, y: 4)
    }

    private var placeholderNode: some View {
        ZStack {
            Color.gray.opacity(0.35)
            Image(systemName: "book.fill")
                .font(.system(size: 28, weight: .semibold))
                .foregroundStyle(.white.opacity(0.85))
        }
    }

    private func nodeLabel(
        lesson: LearningPathLesson,
        alignment: HorizontalAlignment
    ) -> some View {
        VStack(alignment: alignment, spacing: 4) {
            Text(lesson.scenarioTitle ?? "Lesson \(lesson.order)")
                .font(
                    AppFont.custom(
                        size: 14,
                        weight: .medium,
                        relativeTo: .callout
                    )
                )
                .foregroundStyle(Color(hex: "399BDF"))
                .multilineTextAlignment(
                    alignment == .leading ? .leading : .trailing
                )
                .lineLimit(3)

            // Topic always reads first (closer to the node): on left-aligned
            // labels topic sits on the left of the HStack; on right-aligned
            // labels the HStack flips so topic sits on the right — i.e. still
            // adjacent to the node, with level pushed toward the screen edge.
            HStack(spacing: 6) {
                if alignment == .leading {
                    metaText(lesson.topic ?? "HR")
                    metaText(lesson.level)
                } else {
                    metaText(lesson.level)
                    metaText(lesson.topic ?? "HR")
                }
            }
        }
        .frame(
            maxWidth: 175,
            alignment: alignment == .leading ? .leading : .trailing
        )
    }

    private func metaText(_ value: String) -> some View {
        Text(value)
            .font(
                AppFont.custom(size: 10, weight: .medium, relativeTo: .caption2)
            )
            .foregroundStyle(Color(hex: "656565"))
    }

    // MARK: - Starting Point + Target Level pills

    private var startingPointPill: some View {
        endpointPill(
            label: "Starting point",
            title: "\(cefrTagline(for: currentCefr)) (\(currentCefr))",
            icon: "ic_lesson_star",
            tint1: Color(hex: "16D38E"),
            tint2: Color(hex: "00AC6D"),
            iconOnRight: false
        )
    }

    /// `iconOnRight` mirrors the layout so the pill's icon sits next to the
    /// path's last arc end (right side) instead of the screen-centre side.
    private func targetLevelPill(targetCefr: String, iconOnRight: Bool = false)
        -> some View
    {
        endpointPill(
            label: "Target level",
            title: "\(cefrTagline(for: targetCefr)) (\(targetCefr))",
            icon: "img_trophy",
            tint1: Color(hex: "C99A00"),
            tint2: Color(hex: "EDBE25"),
            iconOnRight: iconOnRight
        )
    }

    /// Shared layout for the two bookend pills. Hugs its content
    /// horizontally — the pill is only as wide as icon + text + padding.
    /// `pillRow` then anchors it to the appropriate side of the row.
    private func endpointPill(
        label: String,
        title: String,
        icon: String,
        tint1: Color,
        tint2: Color,
        iconOnRight: Bool
    ) -> some View {
        HStack(spacing: 12) {
            if iconOnRight {
                pillText(label: label, title: title, alignment: .trailing)
                pillIcon(icon)
            } else {
                pillIcon(icon)
                pillText(label: label, title: title, alignment: .leading)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(
                    LinearGradient(
                        stops: [
                            .init(
                                color: tint1,
                                location: 0.0
                            ),
                            .init(
                                color: tint2,
                                location: 1.0
                            ),
                        ],
                        startPoint: UnitPoint(x: 0.2, y: 0),
                        endPoint: UnitPoint(x: 0.8, y: 1)
                    )
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .strokeBorder(
                    LinearGradient(
                        stops: [
                            .init(
                                color: .white,
                                location: 0.0
                            ),
                            .init(
                                color: .white.opacity(0.3),
                                location: 0.5
                            ),
                            .init(
                                color: .white,
                                location: 1.0
                            ),
                        ],
                        startPoint: UnitPoint(x: 0.2, y: 0),
                        endPoint: UnitPoint(x: 0.8, y: 1)
                    ),
                    lineWidth: 2
                )
        )
        .shadow(color: tint1.opacity(0.35), radius: 10, x: 0, y: 6)
    }

    private func pillIcon(_ icon: String) -> some View {
        ZStack {
            Circle()
                .fill(Color.white.opacity(0.28))
                .frame(width: 36, height: 36)
            Image(icon)
                .resizable()
                .scaledToFill()
                .frame(width: 20, height: 20)
        }
    }

    private func pillText(
        label: String,
        title: String,
        alignment: HorizontalAlignment
    ) -> some View {
        VStack(alignment: alignment, spacing: 2) {
            Text(label)
                .font(
                    AppFont.custom(
                        size: 11,
                        weight: .medium,
                        relativeTo: .caption2
                    )
                )
                .foregroundStyle(.white.opacity(0.85))
            Text(title)
                .font(
                    AppFont.custom(
                        size: 15,
                        weight: .bold,
                        relativeTo: .callout
                    )
                )
                .foregroundStyle(.white)
        }
    }

    /// Maps a CEFR code to the marketing-style tagline shown on the pill.
    /// Falls back to "Your level" for codes outside A1–C2.
    private func cefrTagline(for cefr: String) -> String {
        switch cefr.uppercased() {
        case "A1": return "Simple greetings"
        case "A2": return "Everyday chat"
        case "B1": return "Confident talks"
        case "B2": return "Expert in any topic"
        case "C1": return "Native-level fluency"
        case "C2": return "Master communicator"
        default: return "Your level"
        }
    }

    // MARK: - Dashed path

    /// Single brand-coloured stroke for all arcs + connectors. No per-node
    /// state means no per-node colour variation.
    @ViewBuilder
    private func dashedPath(width: CGFloat) -> some View {
        let style = StrokeStyle(
            lineWidth: dashThick,
            lineCap: .round,
            dash: [dashLength, dashGap],
            dashPhase: dashPhase
        )
        let color = Color(hex: "56AAE4")
        ForEach(0..<lessons.count, id: \.self) { index in
            arcPath(index: index, width: width)
                .trim(from: 0, to: trim(forArc: index))
                .stroke(color, style: style)
            if index < lessons.count - 1 {
                connectorLinePath(index: index, width: width)
                    .trim(from: 0, to: trim(forLine: index))
                    .stroke(color, style: style)
            }
        }
    }

    private func arcCenterX(isLeft: Bool, width: CGFloat) -> CGFloat {
        isLeft
            ? edgePadding + arcRadius
            : width - edgePadding - arcRadius
    }

    private func arcPath(index: Int, width: CGFloat) -> Path {
        let isLeft = index.isMultiple(of: 2)
        let segmentY = CGFloat(index) * nodeSpacing + edgeInset
        let cx = arcCenterX(isLeft: isLeft, width: width)
        let arcDirection: Double = isLeft ? -1 : 1
        let steps = 40
        var p = Path()
        p.move(to: CGPoint(x: cx, y: segmentY))
        for s in 1...steps {
            let t = Double(s) / Double(steps)
            let angle = -Double.pi / 2 + arcDirection * .pi * t
            let pt = CGPoint(
                x: cx + arcRadius * cos(angle),
                y: segmentY + arcRadius + arcRadius * sin(angle)
            )
            p.addLine(to: pt)
        }
        return p
    }

    private func connectorLinePath(index: Int, width: CGFloat) -> Path {
        let isLeftArc = index.isMultiple(of: 2)
        let lineY = CGFloat(index + 1) * nodeSpacing + edgeInset
        let leftArcX = arcCenterX(isLeft: true, width: width)
        let rightArcX = arcCenterX(isLeft: false, width: width)
        let lineStartX = isLeftArc ? leftArcX + jointGap : rightArcX - jointGap
        let lineEndX = isLeftArc ? rightArcX : leftArcX
        var p = Path()
        p.move(to: CGPoint(x: lineStartX, y: lineY))
        p.addLine(to: CGPoint(x: lineEndX, y: lineY))
        return p
    }

    // MARK: - Checkpoint overlay

    /// For each checkpoint, finds the lesson by `order == atLesson` and
    /// positions a `CheckPoint` at the **midpoint of the connector line**
    /// that exits that lesson's arc. The bubble extends toward the next
    /// lesson, so on even-indexed (LEFT) lessons it points right, and on
    /// odd-indexed (RIGHT) lessons it points left.
    /// Drops checkpoints whose `atLesson` doesn't match any lesson or that
    /// sit on the last lesson (no connector follows).
    ///
    /// The `type` (and therefore the bubble's palette) is derived from the
    /// checkpoint's index in the response array — cycling through
    /// `[pathProgress, quality, perDim]` — rather than the backend-supplied
    /// `checkpoint.type` string, which is currently free-form. Order
    /// follows the array as returned by the API.
    @ViewBuilder
    private func checkpointOverlay(width: CGFloat) -> some View {
        ForEach(Array(checkpoints.enumerated()), id: \.offset) {
            index,
            checkpoint in
            if let lessonIndex = lessons.firstIndex(where: {
                $0.order == checkpoint.atLesson
            }),
                lessonIndex < lessons.count - 1,
                lessonIndex < revealedCount
            {
                let isLeftLesson = lessonIndex.isMultiple(of: 2)
                // Midpoint of the horizontal connector. Since the arc centers
                // are mirrored around `width / 2`, the connector's midpoint is
                // exactly the screen's horizontal centre.
                let pinX = width / 2
                let lineY = CGFloat(lessonIndex + 1) * nodeSpacing - edgeInset
                positionedCheckpoint(
                    message: checkpoint.message,
                    type: checkpointType(forIndex: index),
                    isLeftLesson: isLeftLesson,
                    cx: pinX,
                    endpointY: lineY,
                    containerWidth: width
                )
            }
        }
    }

    /// Cycles through the three checkpoint palettes by index.
    private func checkpointType(forIndex i: Int) -> LessonCheckpointType {
        let cycle: [LessonCheckpointType] = [.pathProgress, .quality, .perDim]
        return cycle[i % cycle.count]
    }

    /// Anchors a `CheckPoint` so its pin's centre sits at `(cx, endpointY)`.
    /// Horizontal: HStack spacers align the pin column. Vertical: with
    /// `CheckPoint`'s inner HStack using `.top` alignment, the pin's top
    /// edge equals the wrapper's top, so offsetting the wrapper by
    /// `endpointY − pinSize/2` puts the pin's centre exactly on the
    /// connector line. The bubble (multi-line capable) extends downward
    /// from there without needing a height estimate.
    private func positionedCheckpoint(
        message: String,
        type: LessonCheckpointType,
        isLeftLesson: Bool,
        cx: CGFloat,
        endpointY: CGFloat,
        containerWidth: CGFloat
    ) -> some View {
        HStack(alignment: .top, spacing: 0) {
            if isLeftLesson {
                Color.clear.frame(width: max(0, cx - checkpointPinSize / 2))
                CheckPoint(isLeftAligned: true, message: message, type: type)
                Spacer(minLength: 0)
            } else {
                Spacer(minLength: 0)
                CheckPoint(isLeftAligned: false, message: message, type: type)
                Color.clear.frame(
                    width: max(0, containerWidth - cx - checkpointPinSize / 2)
                )
            }
        }
        .frame(width: containerWidth)
        .offset(y: endpointY - checkpointPinSize / 2)
    }

    // MARK: - Animation choreography

    /// 2N − 1 slots — arc i at 2i, connector i at 2i + 1.
    private func trim(forArc i: Int) -> CGFloat { slotTrim(at: 2 * i) }
    private func trim(forLine i: Int) -> CGFloat { slotTrim(at: 2 * i + 1) }

    private func slotTrim(at slot: Int) -> CGFloat {
        let total = max(1, 2 * lessons.count - 1)
        let start = Double(slot) / Double(total)
        let end = Double(slot + 1) / Double(total)
        return CGFloat(
            ((drawProgress - start) / (end - start)).clamped(to: 0...1)
        )
    }

    private func startMarching() {
        guard !isMarching else { return }
        isMarching = true
        withAnimation(.linear(duration: 1.0).repeatForever(autoreverses: false))
        {
            dashPhase = -(dashLength + dashGap)
        }
    }

    /// Replaces the in-flight `.repeatForever` with a zero-duration
    /// animation so subsequent `startMarching` calls don't stack.
    private func stopMarching() {
        guard isMarching else { return }
        isMarching = false
        withAnimation(.linear(duration: 0)) { dashPhase = 0 }
    }
}

extension Comparable {
    fileprivate func clamped(to range: ClosedRange<Self>) -> Self {
        min(max(self, range.lowerBound), range.upperBound)
    }
}

#Preview {
    ScrollView {
        OnboardingLearningPathView(
            lessons: [
                LearningPathLesson(
                    order: 1,
                    lessonRef: "l.1",
                    lessonId: "1",
                    level: "A1",
                    phase: "Foundation",
                    context: "Work",
                    topic: "HR",
                    scenarioTitle: "Tech HR phone screen",
                    backgroundScenario: nil
                ),
                LearningPathLesson(
                    order: 2,
                    lessonRef: "l.2",
                    lessonId: "2",
                    level: "A1",
                    phase: "Foundation",
                    context: "Work",
                    topic: "HR",
                    scenarioTitle: "Follow-up email",
                    backgroundScenario: nil
                ),
                LearningPathLesson(
                    order: 3,
                    lessonRef: "l.3",
                    lessonId: "3",
                    level: "A2",
                    phase: "Foundation",
                    context: "Work",
                    topic: "Remote",
                    scenarioTitle: "Standup update",
                    backgroundScenario: nil
                ),
                LearningPathLesson(
                    order: 4,
                    lessonRef: "l.4",
                    lessonId: "4",
                    level: "A2",
                    phase: "Intermediate",
                    context: "Work",
                    topic: "Emails",
                    scenarioTitle: "Apologise for delay",
                    backgroundScenario: nil
                ),
                LearningPathLesson(
                    order: 5,
                    lessonRef: "l.5",
                    lessonId: "5",
                    level: "B1",
                    phase: "Intermediate",
                    context: "Work",
                    topic: "Emails",
                    scenarioTitle: "Negotiate a deadline",
                    backgroundScenario: nil
                ),
                LearningPathLesson(
                    order: 6,
                    lessonRef: "l.6",
                    lessonId: "6",
                    level: "B1",
                    phase: "Advanced",
                    context: "Work",
                    topic: "Meetings",
                    scenarioTitle: "Defend your proposal",
                    backgroundScenario: nil
                ),
            ],
            checkpoints: [
                LearningPathCheckpoint(
                    atLesson: 2,
                    type: "pathProgress",
                    message: "Phase 1 complete!"
                ),
                LearningPathCheckpoint(
                    atLesson: 4,
                    type: "quality",
                    message: "Strong fluency this week"
                ),
            ],
            currentCefr: "A1",
            targetCefr: "B2"
        )
    }
    .background(AppColor.Brand.primary50)
}
