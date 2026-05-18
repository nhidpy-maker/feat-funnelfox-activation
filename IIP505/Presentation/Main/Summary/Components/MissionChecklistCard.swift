//
//  MissionChecklistCard.swift
//  IIP505
//
//  Created by Tran Anh Quan on 18-05-2026.
//

import SwiftUI

struct MissionChecklistItem: Identifiable, Hashable {
    let id: UUID
    let isCompleted: Bool
    let title: String

    init(id: UUID = UUID(), isCompleted: Bool, title: String) {
        self.id = id
        self.isCompleted = isCompleted
        self.title = title
    }
}

struct MissionChecklistCard: View {
    let iconName: String
    let title: String
    let items: [MissionChecklistItem]
    var isInitiallyExpanded: Bool = true

    private let textColor = AppColor.Summary.bodyText

    var body: some View {
        SummaryGlassCard(
            iconName: iconName,
            title: title,
            isInitiallyExpanded: isInitiallyExpanded
        ) {
            VStack(alignment: .leading, spacing: 10) {
                ForEach(items) { item in
                    row(for: item)
                }
            }
        }
    }

    private func row(for item: MissionChecklistItem) -> some View {
        HStack(alignment: .center, spacing: 8) {
            statusIcon(isCompleted: item.isCompleted)
            Text(item.title)
                .font(AppFont.custom(size: 14, weight: .regular, relativeTo: .subheadline))
                .foregroundStyle(textColor)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func statusIcon(isCompleted: Bool) -> some View {
        let symbol = isCompleted ? "checkmark.circle.fill" : "xmark.circle.fill"
        let tint = isCompleted ? AppColor.Quiz.correctAccent : AppColor.Quiz.incorrectAccent
        return Image(systemName: symbol)
            .font(.system(size: 18, weight: .regular))
            .foregroundStyle(.white, tint)
            .frame(width: 20, height: 20)
    }
}

#Preview("Mission checklist card") {
    ZStack {
        LinearGradient(
            colors: [
                AppColor.Summary.backgroundGradientStart,
                AppColor.Summary.backgroundGradientEnd,
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .ignoresSafeArea()

        MissionChecklistCard(
            iconName: "ic_target",
            title: "2/3 mission completed",
            items: [
                .init(isCompleted: true,  title: "Introduce your name and your role"),
                .init(isCompleted: true,  title: "Say one thing about where you're from or your background"),
                .init(isCompleted: false, title: "Ask Jamie at least one question back"),
            ]
        )
        .padding(20)
    }
}
