import SwiftUI

/// Preference key that propagates the on-screen frame of the `.current` lesson node,
/// measured in the "homeScroll" coordinate space attached to the parent ScrollView.
struct CurrentLessonFrameKey: PreferenceKey {
    static var defaultValue: CGRect = .zero
    static func reduce(value: inout CGRect, nextValue: () -> CGRect) {
        let next = nextValue()
        if next != .zero { value = next }
    }
}

/// Shrinks non-current nodes as they approach the top or bottom edge of the screen.
/// Uses a GeometryReader overlay + onChange so scale updates on every scroll frame.
private struct NodeEdgeScaleModifier: ViewModifier {
    let isCurrent: Bool
    @State private var scale: CGFloat = 1.0

    private let minScale: CGFloat = 0.5
    private let edgeFraction: CGFloat = 0.25

    func body(content: Content) -> some View {
        content
            .scaleEffect(isCurrent ? 1.0 : scale)
            .overlay(alignment: .center) {
                if !isCurrent {
                    GeometryReader { geo in
                        let frame = geo.frame(in: .named("homeScroll"))
                        Color.clear
                            .onChange(of: frame.minY, initial: true) { _, _ in
                                scale = computeScale(centerY: frame.minY + frame.height / 2)
                            }
                    }
                }
            }
    }

    private func computeScale(centerY: CGFloat) -> CGFloat {
        let screenHeight = UIScreen.main.bounds.height
        let edgeZone = screenHeight * edgeFraction
        let distanceFromNearestEdge = min(centerY, screenHeight - centerY)
        guard distanceFromNearestEdge < edgeZone else { return 1.0 }
        let t = distanceFromNearestEdge / edgeZone
        return minScale + (1.0 - minScale) * t
    }
}

struct LearningPathView: View {
    let items: [LearningPathItem]
    var onItemTap: ((LearningPathItem) -> Void)?
    /// Radius of each semicircular arc
    private let arcRadius: CGFloat = 80
    /// Vertical space per node = 2 * arcRadius
    private var nodeSpacing: CGFloat { 2 * arcRadius }
    /// Dash length
    private let dashLength: CGFloat = 11
    /// Dash gap
    private let dashGap: CGFloat = 17
    /// Dash thickness
    private let dashThick: CGFloat = 5
    /// Inset applied at each segment's start so round caps don't overlap at joints
    private let jointGap: CGFloat = 6
    /// Uniform diameter of every lesson button on the path
    private let nodeSize: CGFloat = 80
    /// Breathing room above/below the path so dash strokes don't clip at frame edges
    private let edgeInset: CGFloat = 8
    /// Inset between the arc's outermost point and the screen edge.
    /// Anchors the arc to the edge so the path doesn't clip on narrow phones.
    private let edgePadding: CGFloat = 16
    /// Horizontal offset between arc center and node center. The node sits
    /// slightly outside the arc center (toward the screen edge), so the arc
    /// wraps the node from the inside.
    private var nodeOffsetFromArc: CGFloat { arcRadius * 0.1 }

    /// 0 → 1 on appear, drives per-segment `.trim` so the serpentine draws itself in.
    @State private var drawProgress: Double = 0
    /// Animated toward `-(dashLength + dashGap)` on a 1s linear repeatForever so
    /// dashes appear to march along the path. One full dash unit keeps the loop seamless.
    @State private var dashPhase: CGFloat = 0
    /// Tracks whether the marching animation is currently attached so we don't
    /// stack a second `.repeatForever` on top of an already-running one.
    @State private var isMarching: Bool = false
    /// Number of nodes that have already popped in. Incremented every 60 ms
    /// during the entry animation so each `LearningPathNodeView` reveals in
    /// sequence (`isRevealed` flips when `index < revealedCount`).
    @State private var revealedCount: Int = 0
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        pathContent
            .frame(height: CGFloat(items.count) * nodeSpacing + 2 * edgeInset)
            .task(id: items.map(\.id)) {
                drawProgress = 0
                revealedCount = 0
                stopMarching()
                withAnimation(.easeOut(duration: 1.0)) { drawProgress = 1 }
                startMarching()
                // Stagger the per-node pop-in. Current node uses a slightly
                // bouncier spring than completed/locked nodes (mirrors the
                // demo's active-node treatment).
                for i in 0..<items.count {
                    try? await Task.sleep(nanoseconds: 60_000_000)
                    let isActive: Bool = {
                        if case .current = items[i].state { return true }
                        return false
                    }()
                    let spring: Animation = isActive
                        ? .spring(response: 0.5,  dampingFraction: 0.42)
                        : .spring(response: 0.35, dampingFraction: 0.55)
                    withAnimation(spring) { revealedCount = i + 1 }
                }
            }
            .onChange(of: scenePhase) { _, phase in
                phase == .active ? startMarching() : stopMarching()
            }
            .onDisappear { stopMarching() }
    }

    private var pathContent: some View {
        GeometryReader { geo in
            let width = geo.size.width

            ZStack(alignment: .topLeading) {
                dashedPath(width: width)

                VStack(spacing: 0) {
                    ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                        nodeRow(index: index, item: item)
                    }
                }
                .padding(.top, edgeInset)

                checkpointOverlay(width: width)
            }
        }
    }

    // MARK: - Checkpoint overlay

    /// Pins a `CheckPoint` at the midpoint of each connector line for lessons
    /// that carry a non-nil checkpoint. The last item is skipped because no
    /// segment follows it.
    @ViewBuilder
    private func checkpointOverlay(width: CGFloat) -> some View {
        ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
            if let checkpoint = item.checkpoint, index < items.count - 1 {
                let lessonIsLeft = index.isMultiple(of: 2)
                let leftArcX = arcCenterX(isLeft: true, width: width)
                let rightArcX = arcCenterX(isLeft: false, width: width)
                // Mirror the geometry from `connectorLinePath(index:width:)`.
                let lineStartX = lessonIsLeft ? leftArcX + jointGap : rightArcX - jointGap
                let lineEndX = lessonIsLeft ? rightArcX : leftArcX
                let midX = (lineStartX + lineEndX) / 2
                let lineY = CGFloat(index + 1) * nodeSpacing + edgeInset
                // Bubble extends toward the next arc so the badge reads
                // forward along the path's direction of travel.
                let pinIsLeftAligned = lessonIsLeft

                // 32×32 anchor matches CheckPoint's pin so the pin lands on
                // (midX, lineY) regardless of bubble text length.
                Color.clear
                    .frame(width: 32, height: 32)
                    .overlay(alignment: pinIsLeftAligned ? .leading : .trailing) {
                        CheckPoint(
                            isLeftAligned: pinIsLeftAligned,
                            message: checkpoint.message,
                            type: checkpoint.type
                        )
                    }
                    .position(x: midX, y: lineY - 15)
            }
        }
        .allowsHitTesting(false)
    }

    @ViewBuilder
    private func nodeRow(index: Int, item: LearningPathItem) -> some View {
        let isLeft = index.isMultiple(of: 2)
        // Edge-anchored: padding from screen edge is constant across device widths.
        // Derivation: arc center is at (edgePadding + arcRadius) from the edge, and
        // node center sits `nodeOffsetFromArc` outside that (toward the edge).
        let circlePadding = edgePadding + arcRadius - nodeOffsetFromArc - nodeSize / 2
        let isCurrent: Bool = { if case .current = item.state { return true }; return false }()

        LearningPathNodeView(
            item: item,
            isLeftAligned: isLeft,
            isRevealed: index < revealedCount,
            onTap: { onItemTap?(item) }
        )
        .id(item.id)
        .modifier(NodeEdgeScaleModifier(isCurrent: isCurrent))
        .overlay {
            if isCurrent {
                GeometryReader { geo in
                    Color.clear.preference(
                        key: CurrentLessonFrameKey.self,
                        value: geo.frame(in: .named("homeScroll"))
                    )
                }
            }
        }
        .padding(isLeft ? .leading : .trailing, circlePadding)
        .frame(maxWidth: .infinity, alignment: isLeft ? .leading : .trailing)
        .frame(height: nodeSpacing)
    }

    // MARK: - Dashed path: arcs around nodes + connector lines

    /// N arcs (one per node) + (N − 1) connector lines, interleaved so the
    /// path flows arc 0 → line 0 → arc 1 → line 1 → … → arc N−1.
    /// Each piece is its own `Path` so it gets its own trim slot.
    @ViewBuilder
    private func dashedPath(width: CGFloat) -> some View {
        let style = StrokeStyle(
            lineWidth: dashThick,
            lineCap: .round,
            dash: [dashLength, dashGap],
            dashPhase: dashPhase
        )
        ForEach(0..<items.count, id: \.self) { index in
            arcPath(index: index, width: width)
                .trim(from: 0, to: trim(forArc: index))
                .stroke(items[index].state.circleColor, style: style)
            if index < items.count - 1 {
                connectorLinePath(index: index, width: width)
                    .trim(from: 0, to: trim(forLine: index))
                    .stroke(items[index + 1].state.circleColor, style: style)
            }
        }
    }

    /// Arc center x for the given side, anchored to the corresponding screen edge.
    private func arcCenterX(isLeft: Bool, width: CGFloat) -> CGFloat {
        isLeft
            ? edgePadding + arcRadius
            : width - edgePadding - arcRadius
    }

    /// Half-circle that wraps node `index` on its outer side. 40-step polyline
    /// (not `addArc`) so `.trim()` has linear-parameterised resolution.
    private func arcPath(index: Int, width: CGFloat) -> Path {
        let isLeft = index.isMultiple(of: 2)
        let segmentY = CGFloat(index) * nodeSpacing + edgeInset
        let cx = arcCenterX(isLeft: isLeft, width: width)
        // -1 sweeps through 180° (left side); +1 sweeps through 0° (right side).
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

    /// Horizontal connector from the end of arc `index` to the start of arc
    /// `index + 1`. Lives at row (index + 1)'s top (Y of the next arc).
    /// `jointGap` insets the start so the round caps don't overlap the
    /// outgoing arc's end cap. Line length stretches with screen width.
    private func connectorLinePath(index: Int, width: CGFloat) -> Path {
        let isLeftArc = index.isMultiple(of: 2)
        let lineY = CGFloat(index + 1) * nodeSpacing + edgeInset
        let leftArcX = arcCenterX(isLeft: true, width: width)
        let rightArcX = arcCenterX(isLeft: false, width: width)
        let lineStartX = isLeftArc ? leftArcX + jointGap : rightArcX - jointGap
        let lineEndX   = isLeftArc ? rightArcX            : leftArcX
        var p = Path()
        p.move(to: CGPoint(x: lineStartX, y: lineY))
        p.addLine(to: CGPoint(x: lineEndX, y: lineY))
        return p
    }

    // MARK: - Animation choreography

    /// `drawProgress` is split across (2N − 1) slots — arc i at slot 2i,
    /// connector line i at slot 2i + 1. Equal time per slot so each piece
    /// draws at the same visible speed.
    private func trim(forArc i: Int) -> CGFloat {
        slotTrim(at: 2 * i)
    }
    private func trim(forLine i: Int) -> CGFloat {
        slotTrim(at: 2 * i + 1)
    }
    private func slotTrim(at slot: Int) -> CGFloat {
        let total = max(1, 2 * items.count - 1)
        let start = Double(slot) / Double(total)
        let end = Double(slot + 1) / Double(total)
        return CGFloat(((drawProgress - start) / (end - start)).clamped(to: 0...1))
    }

    private func startMarching() {
        guard !isMarching else { return }
        isMarching = true
        withAnimation(.linear(duration: 1.0).repeatForever(autoreverses: false)) {
            dashPhase = -(dashLength + dashGap)
        }
    }

    /// Cancels the in-flight `.repeatForever` by replacing it with a zero-duration
    /// animation on the same state. Using `Transaction.disablesAnimations` here
    /// doesn't detach the previous animation — subsequent `startMarching` calls
    /// would stack a second loop on top, doubling visual speed on each
    /// background → foreground cycle.
    private func stopMarching() {
        guard isMarching else { return }
        isMarching = false
        withAnimation(.linear(duration: 0)) {
            dashPhase = 0
        }
    }
}

private extension Comparable {
    func clamped(to range: ClosedRange<Self>) -> Self {
        min(max(self, range.lowerBound), range.upperBound)
    }
}

#Preview {
    ScrollView {
        LearningPathView(
            items: [
                LearningPathItem(id: "1", title: "First Day at the Office", category: "JOB HUNTING", subcategory: "HR Phone Screen", state: .completed(.good), scoreDetail: nil, checkpoint: LessonCheckpoint(type: .pathProgress, message: "Quarter of the Way There")),
                LearningPathItem(id: "2", title: "First Day at the Office", category: "JOB HUNTING", subcategory: "HR Phone Screen", state: .completed(.medium), scoreDetail: nil, checkpoint: nil),
                LearningPathItem(id: "3", title: "First Day at the Office", category: "JOB HUNTING", subcategory: "HR Phone Screen", state: .completed(.bad), scoreDetail: nil, checkpoint: LessonCheckpoint(type: .quality, message: "Built a Solid Foundation")),
                LearningPathItem(id: "4", title: "First Day at the Office", category: "JOB HUNTING", subcategory: "HR Phone Screen", state: .current, scoreDetail: nil, checkpoint: nil),
                LearningPathItem(id: "5", title: "First Day at the Office", category: "JOB HUNTING", subcategory: "HR Phone Screen", state: .locked, scoreDetail: nil, checkpoint: nil),
                LearningPathItem(id: "6", title: "First Day at the Office", category: "JOB HUNTING", subcategory: "HR Phone Screen", state: .locked, scoreDetail: nil, checkpoint: nil),
            ]
        ) { item in
            print("Tapped: \(item.title)")
        }
    }
    .background(AppColor.Brand.primary50)
}
