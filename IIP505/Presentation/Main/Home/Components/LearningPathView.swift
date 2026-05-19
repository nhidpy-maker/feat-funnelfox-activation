import SwiftUI

struct LearningPathView: View {
    let items: [LearningPathItem]
    var onItemTap: ((LearningPathItem) -> Void)?
    /// Radius of each semicircular arc
    private let arcRadius: CGFloat = 80
    /// Horizontal distance from centerX to where the arc starts (line spans 2 * lineW total)
    private let lineW: CGFloat = 110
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

    var body: some View {
        GeometryReader { geo in
            let centerX = geo.size.width / 2

            ZStack(alignment: .topLeading) {
                dashedPath(centerX: centerX)

                VStack(spacing: 0) {
                    ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                        let isLeft = index.isMultiple(of: 2)
                        let circlePadding = centerX - lineW - arcRadius * 0.1 - nodeSize / 2

                        LearningPathNodeView(
                            item: item,
                            isLeftAligned: isLeft,
                            onTap: { onItemTap?(item) }
                        )
                        .padding(isLeft ? .leading : .trailing, circlePadding)
                        .frame(maxWidth: .infinity, alignment: isLeft ? .leading : .trailing)
                        .frame(height: nodeSpacing)
                    }
                }
                .padding(.top, edgeInset)
            }
        }
        .frame(height: CGFloat(items.count) * nodeSpacing + 2 * edgeInset)
    }

    // MARK: - Dashed path: line → arc → line per segment

    @ViewBuilder
    private func dashedPath(centerX: CGFloat) -> some View {
        Canvas { context, size in
            guard !items.isEmpty else { return }

            let dashStyle = StrokeStyle(
                lineWidth: dashThick,
                lineCap: .round,
                dash: [dashLength, dashGap]
            )

            for index in 0..<items.count {
                let isLeft = index.isMultiple(of: 2)
                let segmentY = CGFloat(index) * nodeSpacing + edgeInset

                var segment = Path()

                if isLeft {
                    // Line going LEFT, then arc bulging LEFT
                    segment.move(to: CGPoint(x: centerX + lineW - jointGap, y: segmentY))
                    segment.addLine(to: CGPoint(x: centerX - lineW, y: segmentY))

                    segment.addArc(
                        center: CGPoint(x: centerX - lineW, y: segmentY + arcRadius),
                        radius: arcRadius,
                        startAngle: .degrees(-90),
                        endAngle: .degrees(90),
                        clockwise: true  // counter-clockwise on screen → sweeps LEFT
                    )
                } else {
                    // Line going RIGHT, then arc bulging RIGHT
                    segment.move(to: CGPoint(x: centerX - lineW + jointGap, y: segmentY))
                    segment.addLine(to: CGPoint(x: centerX + lineW, y: segmentY))

                    segment.addArc(
                        center: CGPoint(x: centerX + lineW, y: segmentY + arcRadius),
                        radius: arcRadius,
                        startAngle: .degrees(-90),
                        endAngle: .degrees(90),
                        clockwise: false  // clockwise on screen → sweeps RIGHT
                    )
                }

                let segmentColor = items[index].state.circleColor
                context.stroke(segment, with: .color(segmentColor), style: dashStyle)
            }
        }
    }
}

#Preview {
    ScrollView {
        LearningPathView(
            items: [
                LearningPathItem(id: "1", title: "First Day at the Office", category: "JOB HUNTING", subcategory: "HR Phone Screen", state: .completed(.good), scoreDetail: nil),
                LearningPathItem(id: "2", title: "First Day at the Office", category: "JOB HUNTING", subcategory: "HR Phone Screen", state: .completed(.medium), scoreDetail: nil),
                LearningPathItem(id: "3", title: "First Day at the Office", category: "JOB HUNTING", subcategory: "HR Phone Screen", state: .completed(.bad), scoreDetail: nil),
                LearningPathItem(id: "4", title: "First Day at the Office", category: "JOB HUNTING", subcategory: "HR Phone Screen", state: .current, scoreDetail: nil),
                LearningPathItem(id: "5", title: "First Day at the Office", category: "JOB HUNTING", subcategory: "HR Phone Screen", state: .locked, scoreDetail: nil),
                LearningPathItem(id: "6", title: "First Day at the Office", category: "JOB HUNTING", subcategory: "HR Phone Screen", state: .locked, scoreDetail: nil),
            ]
        ) { item in
            print("Tapped: \(item.title)")
        }
    }
    .background(AppColor.Brand.primary50)
}
