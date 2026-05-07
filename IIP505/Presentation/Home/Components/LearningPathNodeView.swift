//
//  LearningPathNodeView.swift
//  IIP505
//
//  Created by Tran Anh Quan on 07-05-2026.
//

import SwiftUI

struct LearningPathNodeView: View {
    let item: LearningPathItem
    let isLeftAligned: Bool

    var body: some View {
        HStack(spacing: 16) {
            if isLeftAligned {
                nodeCircle
                nodeText(alignment: .leading)
                Spacer()
            } else {
                Spacer()
                nodeText(alignment: .trailing)
                nodeCircle
            }
        }
        .padding(.horizontal, 32)
    }

    private var nodeCircle: some View {
        ZStack {
            Circle()
                .fill(item.state.circleColor)
                .frame(width: item.state.circleSize, height: item.state.circleSize)
                .shadow(
                    color: item.state.circleColor.opacity(item.state.shadowRadius > 0 ? 0.5 : 0),
                    radius: item.state.shadowRadius,
                    x: 0,
                    y: 6
                )

            if item.state == .current {
                Circle()
                    .stroke(Color.white.opacity(0.8), lineWidth: 2)
                    .frame(width: item.state.circleSize, height: item.state.circleSize)
            }

            Image(nodeIcon)
                .scaledToFit()
                .frame(width: item.state.circleSize * 0.44, height: item.state.circleSize * 0.44)
                .foregroundStyle(.white)
        }
    }

    private func nodeText(alignment: HorizontalAlignment) -> some View {
        VStack(alignment: alignment, spacing: 6) {
            Text(item.title)
                .font(AppFont.custom(size: 16, weight: .bold, relativeTo: .callout))
                .foregroundStyle(item.state.titleColor)
                .multilineTextAlignment(alignment == .leading ? .leading : .trailing)
                .frame(width: 100, alignment: alignment == .leading ? .leading : .trailing)

            Text(item.category.uppercased())
                .font(AppFont.custom(size: 12, weight: .medium, relativeTo: .caption))
                .foregroundStyle(AppColor.textSecondary)
                .tracking(0.5)
        }
    }

    private var nodeIcon: String {
        switch item.state {
        case .completed: "loudspeaker_green"
        case .upcoming:  "loudspeaker_yeallow"
        case .current:   "message"
        case .locked:    "loudspeaker_white"
        }
    }
}

#Preview {
    VStack(spacing: 32) {
        LearningPathNodeView(
            item: LearningPathItem(id: UUID(), title: "First Day at the Office", category: "Career", state: .completed),
            isLeftAligned: true
        )
        LearningPathNodeView(
            item: LearningPathItem(id: UUID(), title: "First Day at the Office", category: "Travel", state: .current),
            isLeftAligned: false
        )
        LearningPathNodeView(
            item: LearningPathItem(id: UUID(), title: "First Day at the Office", category: "Travel", state: .locked),
            isLeftAligned: true
        )
    }
    .background(AppColor.Brand.primary50)
}
