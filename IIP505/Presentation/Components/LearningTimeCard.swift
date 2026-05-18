//
//  LearningTimeCard.swift
//  IIP505
//
//  Created by Tran Anh Quan on 16-05-2026.
//

import SwiftUI

struct LearningTimeCardData: Equatable {
    let title: String
    let period: String
    let totalLabel: String
    let totalValue: String
    let averageLabel: String
    let averageValue: String
    let chart: WeeklyBarChartData
}

extension LearningTimeCardData {
    static let preview = LearningTimeCardData(
        title: "Learning Time",
        period: "This week",
        totalLabel: "Total",
        totalValue: "2h 20m",
        averageLabel: "Average",
        averageValue: "23 mins",
        chart: .preview
    )
}

struct LearningTimeCard: View {
    let data: LearningTimeCardData
    var onPeriodTap: (() -> Void)? = nil

    private let titleFont   = AppFont.custom(size: 16, weight: .bold,    relativeTo: .callout)
    private let periodFont  = AppFont.custom(size: 12, weight: .regular, relativeTo: .caption)
    private let statLabelFont = AppFont.custom(size: 12, weight: .medium, relativeTo: .caption)
    private let statValueFont = AppFont.custom(size: 14, weight: .bold,   relativeTo: .subheadline)

    private let titleColor      = Color(hex: "#202020")
    private let periodColor     = Color(hex: "#878787")
    private let statLabelColor  = Color(hex: "#777676")
    private let statValueColor  = Color(hex: "#454545")
    private let cardFill        = Color.white.opacity(0.4)

    var body: some View {
        VStack(spacing: 8) {
            header
            statsRow
            WeeklyBarChart(data: data.chart)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background {
            RoundedRectangle(cornerRadius: 16).fill(cardFill)
        }
        .overlay {
            RoundedRectangle(cornerRadius: 16)
                .stroke(borderGradient, lineWidth: 1)
        }
        .shadow(color: .black.opacity(0.05), radius: 14, x: 0, y: 4)
    }

    private var header: some View {
        HStack {
            Text(data.title)
                .font(titleFont)
                .foregroundStyle(titleColor)
            Spacer(minLength: 0)
            Button {
                onPeriodTap?()
            } label: {
                HStack(spacing: 4) {
                    Text(data.period)
                        .font(periodFont)
                        .foregroundStyle(periodColor)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 10, weight: .regular))
                        .foregroundStyle(periodColor)
                }
            }
            .buttonStyle(.plain)
            .disabled(onPeriodTap == nil)
        }
    }

    private var statsRow: some View {
        HStack(spacing: 8) {
            statCell(label: data.totalLabel, value: data.totalValue)
            statCell(label: data.averageLabel, value: data.averageValue)
        }
    }

    private func statCell(label: String, value: String) -> some View {
        VStack(spacing: 0) {
            Text(label)
                .font(statLabelFont)
                .foregroundStyle(statLabelColor)
            Text(value)
                .font(statValueFont)
                .foregroundStyle(statValueColor)
        }
        .frame(maxWidth: .infinity)
    }

    private var borderGradient: LinearGradient {
        LinearGradient(
            stops: [
                .init(color: .white,            location: 0),
                .init(color: .white.opacity(0), location: 0.5),
                .init(color: .white,            location: 1),
            ],
            startPoint: .top,
            endPoint: .bottom
        )
    }
}

#Preview("Learning time card") {
    ZStack {
        LinearGradient(
            colors: [Color(hex: "#eef2ff"), Color(hex: "#fce8f3")],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .ignoresSafeArea()

        LearningTimeCard(data: .preview)
            .padding(20)
    }
}
