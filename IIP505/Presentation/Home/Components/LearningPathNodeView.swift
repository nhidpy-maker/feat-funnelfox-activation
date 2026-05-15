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
    var onTap: (() -> Void)?

    var body: some View {
        HStack(spacing: 20) {
            if isLeftAligned {
                nodeButton
                nodeText(alignment: .leading)
            } else {
                nodeText(alignment: .trailing)
                nodeButton
            }
        }
    }

    @ViewBuilder
    private var nodeButton: some View {
        switch item.state {
        case .completed(let assessment):
            CompletedLessonButton(
                icon: item.state.icon,
                assessment: assessment,
                action: { onTap?() }
            )
        case .current:
            OngoingLessonButton(
                icon: item.state.icon,
                action: { onTap?() }
            )
        case .locked:
            LockedLessonButton(
                icon: item.state.icon,
                action: { onTap?() }
            )
        }
    }

    private func nodeText(alignment: HorizontalAlignment) -> some View {
        VStack(alignment: alignment, spacing: 4) {
            Text(item.title)
                .font(AppFont.custom(size: 16, weight: .bold, relativeTo: .callout))
                .foregroundStyle(item.state.titleColor)
                .multilineTextAlignment(alignment == .leading ? .leading : .trailing)
                .frame(width: .infinity, alignment: alignment == .leading ? .leading : .trailing)

            Text(item.category.uppercased())
                .font(AppFont.custom(size: 12, weight: .medium, relativeTo: .caption))
                .foregroundStyle(Color(hex: "656565"))
                .tracking(0.5)

            Text(item.subcategory)
                .font(AppFont.custom(size: 12, weight: .medium, relativeTo: .caption))
                .foregroundStyle(Color(hex: "838383"))
                .lineLimit(1)
        }
    }
}

#Preview {
    VStack(spacing: 32) {
        LearningPathNodeView(
            item: LearningPathItem(id: UUID(), title: "First Day at the Office", category: "JOB HUNTING", subcategory: "HR Phone Screen", state: .completed(.good)),
            isLeftAligned: true,
            onTap: { print("Tapped completed") }
        )
        LearningPathNodeView(
            item: LearningPathItem(id: UUID(), title: "First Day at the Office", category: "JOB HUNTING", subcategory: "HR Phone Screen", state: .current),
            isLeftAligned: false,
            onTap: { print("Tapped current") }
        )
        LearningPathNodeView(
            item: LearningPathItem(id: UUID(), title: "First Day at the Office", category: "JOB HUNTING", subcategory: "HR Phone Screen", state: .locked),
            isLeftAligned: true,
            onTap: { print("Tapped locked") }
        )
    }
    .background(AppColor.Brand.primary50)
}
