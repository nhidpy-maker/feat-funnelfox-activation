//
//  SummaryReviewCard.swift
//  IIP505
//
//  Created by Tran Anh Quan on 18-05-2026.
//

import SwiftUI

struct SummaryReviewItem: Identifiable, Hashable {
    let id: UUID
    let isCorrect: Bool
    let title: String
    let subtitles: [String]

    init(
        id: UUID = UUID(),
        isCorrect: Bool,
        title: String,
        subtitles: [String] = []
    ) {
        self.id = id
        self.isCorrect = isCorrect
        self.title = title
        self.subtitles = subtitles
    }
}

enum SummaryReviewLayout: Equatable {
    case grid(columns: Int = 2, cellWidth: CGFloat = 200)
    case list
}

struct SummaryReviewCard: View {
    let iconName: String
    let title: String
    let layout: SummaryReviewLayout
    let items: [SummaryReviewItem]
    var isInitiallyExpanded: Bool = true

    var body: some View {
        SummaryGlassCard(
            iconName: iconName,
            title: title,
            isInitiallyExpanded: isInitiallyExpanded
        ) {
            content
        }
    }

    @ViewBuilder
    private var content: some View {
        switch layout {
        case let .grid(columns, cellWidth):
            gridContent(rows: max(1, columns), cellWidth: cellWidth)
        case .list:
            VStack(spacing: 10) {
                ForEach(items) { item in
                    SummaryReviewItemCell(item: item, style: .list)
                }
            }
        }
    }

    private func gridContent(rows: Int, cellWidth: CGFloat) -> some View {
        let columns = items.chunked(into: rows)
        return ScrollView(.horizontal, showsIndicators: false) {
            Grid(alignment: .topLeading, horizontalSpacing: 10, verticalSpacing: 10) {
                ForEach(0..<rows, id: \.self) { rowIndex in
                    GridRow {
                        ForEach(columns.indices, id: \.self) { columnIndex in
                            if rowIndex < columns[columnIndex].count {
                                SummaryReviewItemCell(item: columns[columnIndex][rowIndex], style: .grid)
                                    .frame(width: cellWidth)
                            } else {
                                Color.clear.frame(width: cellWidth, height: 0)
                            }
                        }
                    }
                }
            }
        }
    }
}

private struct SummaryReviewItemCell: View {
    enum Style { case grid, list }

    let item: SummaryReviewItem
    let style: Style

    private let cornerRadius: CGFloat = 12
    private let titleColor = AppColor.Summary.cellTitle
    private let metaColor  = AppColor.Summary.metaText

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            statusIcon
            VStack(alignment: .leading, spacing: 4) {
                Text(item.title)
                    .font(AppFont.custom(size: 14, weight: .semibold, relativeTo: .subheadline))
                    .foregroundStyle(titleColor)
                    .lineLimit(2)
                    .frame(maxWidth: .infinity, alignment: .leading)

                if !item.subtitles.isEmpty {
                    subtitleStack
                }
            }
        }
        .padding(12)
        .background {
            RoundedRectangle(cornerRadius: cornerRadius)
                .fill(AppColor.Summary.cellFill)
        }
        .overlay {
            RoundedRectangle(cornerRadius: cornerRadius)
                .stroke(cellBorder, lineWidth: 1)
        }
        .shadow(color: .black.opacity(0.05), radius: 14, x: 0, y: 4)
    }

    @ViewBuilder
    private var statusIcon: some View {
        let symbol = item.isCorrect ? "checkmark.circle.fill" : "xmark.circle.fill"
        let tint = item.isCorrect ? AppColor.Quiz.correctAccent : AppColor.Quiz.incorrectAccent
        Image(systemName: symbol)
            .font(.system(size: 22, weight: .regular))
            .foregroundStyle(.white, tint)
            .frame(width: 24, height: 24)
    }

    @ViewBuilder
    private var subtitleStack: some View {
        switch style {
        case .grid:
            VStack(alignment: .leading, spacing: 2) {
                ForEach(item.subtitles, id: \.self) { line in
                    subtitleText(line)
                        .lineLimit(2)
                }
            }
        case .list:
            HStack(spacing: 12) {
                ForEach(item.subtitles, id: \.self) { line in
                    subtitleText(line)
                        .lineLimit(1)
                }
            }
        }
    }

    private func subtitleText(_ text: String) -> some View {
        Text(text)
            .font(AppFont.custom(size: 12, weight: .regular, relativeTo: .caption))
            .foregroundStyle(metaColor)
    }

    private var cellBorder: LinearGradient {
        LinearGradient(
            stops: [
                .init(color: .white,             location: 0),
                .init(color: .white.opacity(0),  location: 0.5),
                .init(color: .white.opacity(0.5), location: 1),
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}

private extension Array {
    func chunked(into size: Int) -> [[Element]] {
        guard size > 0 else { return [self] }
        return stride(from: 0, to: count, by: size).map {
            Array(self[$0..<Swift.min($0 + size, count)])
        }
    }
}

#Preview("Summary review cards") {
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

        ScrollView {
            VStack(spacing: 16) {
                SummaryReviewCard(
                    iconName: "ic_dictionary",
                    title: "3/6 corrected words",
                    layout: .grid(columns: 2),
                    items: [
                        .init(isCorrect: true,  title: "catch up", subtitles: ["Scenario: Used correctly", "Quiz: Correct"]),
                        .init(isCorrect: true,  title: "catch up", subtitles: ["Scenario: Used correctly", "Quiz: Correct"]),
                        .init(isCorrect: false, title: "catch up", subtitles: ["Scenario: Not used", "Quiz: Incorrect"]),
                        .init(isCorrect: true,  title: "catch up", subtitles: ["Scenario: Used correctly", "Quiz: Correct"]),
                        .init(isCorrect: false, title: "catch up", subtitles: ["Scenario: Not used", "Quiz: Incorrect"]),
                        .init(isCorrect: true,  title: "catch up", subtitles: ["Scenario: Used correctly", "Quiz: Correct"])
                    ]
                )

                SummaryReviewCard(
                    iconName: "ic_speech_message",
                    title: "3/6 corrected phrases",
                    layout: .list,
                    items: [
                        .init(isCorrect: true,  title: "Hi, I'm [name] — nice to meet you!", subtitles: ["Scenario: Not used", "Quiz: Incorrect"]),
                        .init(isCorrect: false, title: "Hi, I'm [name] — nice to meet you!", subtitles: ["Scenario: Not used", "Quiz: Incorrect"]),
                        .init(isCorrect: true,  title: "Hi, I'm [name] — nice to meet you!", subtitles: ["Scenario: Not used", "Quiz: Incorrect"]),
                    ]
                )
            }
            .padding(20)
        }
    }
}
