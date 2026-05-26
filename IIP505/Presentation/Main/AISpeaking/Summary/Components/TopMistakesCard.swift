//
//  TopMistakesCard.swift
//  IIP505
//
//  Created by Tran Anh Quan on 18-05-2026.
//

import SwiftUI

struct TopMistakeItem: Identifiable, Hashable {
    let id: UUID
    let mistakeText: String
    let correctionText: String

    init(id: UUID = UUID(), mistakeText: String, correctionText: String) {
        self.id = id
        self.mistakeText = mistakeText
        self.correctionText = correctionText
    }
}

struct TopMistakesCard: View {
    var iconName: String? = nil
    let title: String
    let items: [TopMistakeItem]
    var isInitiallyExpanded: Bool = true

    private let mistakeColor    = AppColor.Summary.mistake
    private let correctionColor = AppColor.Summary.correction
    private let dividerColor    = AppColor.Summary.divider

    var body: some View {
        SummaryGlassCard(
            iconName: iconName,
            title: title,
            isInitiallyExpanded: isInitiallyExpanded
        ) {
            VStack(alignment: .leading, spacing: 8) {
                ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                    row(for: item)
                    if index < items.count - 1 {
                        divider
                    }
                }
            }
        }
    }

    private func row(for item: TopMistakeItem) -> some View {
        HStack(alignment: .center, spacing: 8) {
            statusIcon(for: item)
            VStack(alignment: .leading, spacing: 2) {
                // Chỉ hiển thị dòng đỏ khi có nội dung (AI feedback items không có mistakeText)
                if !item.mistakeText.isEmpty {
                    Text(item.mistakeText)
                        .font(AppFont.custom(size: 14, weight: .regular, relativeTo: .subheadline))
                        .foregroundStyle(mistakeColor)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .lineLimit(2)
                }
                Text(item.correctionText)
                    .font(AppFont.custom(size: 14, weight: .semibold, relativeTo: .subheadline))
                    .foregroundStyle(correctionColor)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .lineLimit(3)
            }
        }
    }

    /// Icon thay đổi tuỳ theo loại item:
    /// - Có `mistakeText`  → xmark đỏ (lỗi cần sửa)
    /// - Không `mistakeText` → checkmark xanh (gợi ý / feedback tích cực)
    @ViewBuilder
    private func statusIcon(for item: TopMistakeItem) -> some View {
        if item.mistakeText.isEmpty {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 18, weight: .regular))
                .foregroundStyle(.white, correctionColor)
                .frame(width: 20, height: 20)
        } else {
            Image(systemName: "xmark.circle.fill")
                .font(.system(size: 18, weight: .regular))
                .foregroundStyle(.white, mistakeColor)
                .frame(width: 20, height: 20)
        }
    }

    private var divider: some View {
        Rectangle()
            .fill(dividerColor)
            .frame(maxWidth: .infinity)
            .frame(height: 1)
    }
}

#Preview("Top mistakes card") {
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

        TopMistakesCard(
            title: "Top Mistakes",
            items: [
                .init(mistakeText: "I am work in accounting", correctionText: "I work in accounting"),
                .init(mistakeText: "I am work in accounting", correctionText: "I work in accounting"),
                .init(mistakeText: "I am work in accounting", correctionText: "I work in accounting"),
            ]
        )
        .padding(20)
    }
}
