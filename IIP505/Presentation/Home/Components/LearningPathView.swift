//
//  LearningPathView.swift
//  IIP505
//
//  Created by Tran Anh Quan on 07-05-2026.
//

import SwiftUI

struct LearningPathView: View {
    let items: [LearningPathItem]

    private let nodeSpacing: CGFloat = 160
    private let leftAnchorX: CGFloat = 90
    private let rightAnchorX: CGFloat = 290

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .topLeading) {
                windingPath(width: geo.size.width)

                VStack(spacing: 0) {
                    ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                        LearningPathNodeView(item: item, isLeftAligned: index.isMultiple(of: 2))
                            .frame(height: nodeSpacing)
                    }
                }
            }
        }
        .frame(height: CGFloat(items.count) * nodeSpacing)
        .padding(.top, 16)
    }

    // MARK: - Winding Path

    @ViewBuilder
    private func windingPath(width: CGFloat) -> some View {
        Canvas { context, size in
            guard items.count > 1 else { return }

            var path = Path()
            let halfNodeSpacing = nodeSpacing / 2

            for index in 0..<(items.count - 1) {
                let isCurrentLeft = index.isMultiple(of: 2)
                let startX = isCurrentLeft ? leftAnchorX : rightAnchorX
                let endX   = isCurrentLeft ? rightAnchorX : leftAnchorX

                let startY = CGFloat(index) * nodeSpacing + halfNodeSpacing
                let endY   = CGFloat(index + 1) * nodeSpacing + halfNodeSpacing

                let controlY = (startY + endY) / 2

                path.move(to: CGPoint(x: startX, y: startY))
                path.addCurve(
                    to: CGPoint(x: endX, y: endY),
                    control1: CGPoint(x: startX, y: controlY),
                    control2: CGPoint(x: endX, y: controlY)
                )
            }

            context.stroke(
                path,
                with: .color(AppColor.textTertiary.opacity(0.4)),
                style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [8, 6])
            )
        }
    }
}

#Preview {
    ScrollView {
        LearningPathView(items: [
            LearningPathItem(id: UUID(), title: "First Day at the Office", category: "Career",  state: .completed),
            LearningPathItem(id: UUID(), title: "First Day at the Office", category: "Career",  state: .upcoming),
            LearningPathItem(id: UUID(), title: "First Day at the Office", category: "Travel",  state: .upcoming),
            LearningPathItem(id: UUID(), title: "First Day at the Office", category: "Travel",  state: .current),
            LearningPathItem(id: UUID(), title: "First Day at the Office", category: "Travel",  state: .locked),
            LearningPathItem(id: UUID(), title: "First Day at the Office", category: "Travel",  state: .locked),
        ])
    }
    .background(AppColor.Brand.primary50)
}
