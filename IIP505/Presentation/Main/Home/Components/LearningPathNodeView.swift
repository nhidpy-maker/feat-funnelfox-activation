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
    /// Driven by the parent's stagger. Toggles the pop-in for this row.
    /// Defaults to `true` so previews and any caller that doesn't pass it
    /// render fully visible.
    var isRevealed: Bool = true
    var onTap: (() -> Void)?

    @State private var isExpanded = false
    @State private var showCardBelow = true
    @State private var nodeHeight: CGFloat = 80
    /// Continuous breathing scale applied only to the current node, started
    /// once `isRevealed` flips true.
    @State private var pulseScale: CGFloat = 1.0

    private var isCurrent: Bool {
        if case .current = item.state { return true }
        return false
    }

    var body: some View {
        HStack(spacing: 20) {
            if isLeftAligned {
                nodeButton
                    .scaleEffect((isRevealed ? 1.0 : 0.3) * (isCurrent ? pulseScale : 1.0))
                    .opacity(isRevealed ? 1 : 0)
                    .offset(y: isRevealed ? 0 : 20)
                nodeText(alignment: .leading)
                    .opacity(isRevealed ? 1 : 0)
                    .offset(x: isRevealed ? 0 : -12, y: isRevealed ? 0 : 8)
            } else {
                nodeText(alignment: .trailing)
                    .opacity(isRevealed ? 1 : 0)
                    .offset(x: isRevealed ? 0 : 12, y: isRevealed ? 0 : 8)
                nodeButton
                    .scaleEffect((isRevealed ? 1.0 : 0.3) * (isCurrent ? pulseScale : 1.0))
                    .opacity(isRevealed ? 1 : 0)
                    .offset(y: isRevealed ? 0 : 20)
            }
        }
        .onChange(of: isRevealed) { _, revealed in
            guard revealed, isCurrent else { return }
            withAnimation(.easeInOut(duration: 1.1).repeatForever(autoreverses: true)) {
                pulseScale = 1.14
            }
        }
        // Card below: anchor overlay to top of HStack, push card down by nodeHeight
        .overlay(alignment: .top) {
            if showCardBelow && isExpanded, let detail = item.scoreDetail {
                VStack(spacing: 8) {
                    Color.clear.frame(height: nodeHeight)
                    reportCard(detail: detail)
                }
                .fixedSize(horizontal: false, vertical: true)
                .transition(.opacity.combined(with: .move(edge: .bottom)))
            }
        }
        // Card above: anchor overlay to bottom of HStack, push card up by nodeHeight
        .overlay(alignment: .bottom) {
            if !showCardBelow && isExpanded, let detail = item.scoreDetail {
                VStack(spacing: 8) {
                    reportCard(detail: detail)
                    Color.clear.frame(height: nodeHeight)
                }
                .fixedSize(horizontal: false, vertical: true)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .onGeometryChange(for: CGFloat.self) { proxy in
            proxy.size.height
        } action: { h in
            nodeHeight = h
        }
        .onGeometryChange(for: CGFloat.self) { proxy in
            proxy.frame(in: .global).midY
        } action: { midY in
            showCardBelow = midY < UIScreen.main.bounds.height / 2
        }
        .zIndex(isExpanded ? 1 : 0)
    }

    // MARK: - Report Card

    private func reportCard(detail: LessonScoreDetail) -> some View {
        LessonReportCardView(
            title: item.title,
            category: item.category,
            subCategory: item.subcategory,
            overallScore: detail.overallScore,
            skills: detail.skills
        )
        .padding(.horizontal, 4)
    }

    // MARK: - Node Button

    @ViewBuilder
    private var nodeButton: some View {
        switch item.state {
        case .completed(let assessment):
            CompletedLessonButton(
                icon: item.state.icon,
                assessment: assessment,
                action: {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                        isExpanded.toggle()
                    }
                }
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

    // MARK: - Node Text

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
            item: LearningPathItem(id: "1", title: "First Day at the Office", category: "JOB HUNTING", subcategory: "HR Phone Screen", state: .completed(.good), scoreDetail: LessonScoreDetail(
                overallScore: 82,
                skills: [
                    SkillProgress(name: "Pronunciation",   value: 85, color: Color(hex: "9272F2")),
                    SkillProgress(name: "Fluency",         value: 78, color: Color(hex: "F46906")),
                    SkillProgress(name: "Grammar",         value: 90, color: Color(hex: "18CFD6")),
                    SkillProgress(name: "Vocabulary",      value: 80, color: Color(hex: "F66BA7")),
                    SkillProgress(name: "Task Completion", value: 75, color: Color(hex: "42CE0F")),
                    SkillProgress(name: "Register",        value: 88, color: Color(hex: "F66BF4")),
                ]
            ), checkpoint: nil),
            isLeftAligned: true,
            onTap: { print("Tapped completed") }
        )
        LearningPathNodeView(
            item: LearningPathItem(id: "0", title: "First Day at the Office", category: "JOB HUNTING", subcategory: "HR Phone Screen", state: .current, scoreDetail: nil, checkpoint: nil),
            isLeftAligned: false,
            onTap: { print("Tapped current") }
        )
        LearningPathNodeView(
            item: LearningPathItem(id: "2", title: "First Day at the Office", category: "JOB HUNTING", subcategory: "HR Phone Screen", state: .locked, scoreDetail: nil, checkpoint: nil),
            isLeftAligned: true,
            onTap: { print("Tapped locked") }
        )
    }
    .background(AppColor.Brand.primary50)
}
