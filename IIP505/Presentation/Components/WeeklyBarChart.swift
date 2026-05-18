//
//  WeeklyBarChart.swift
//  IIP505
//
//  Created by Tran Anh Quan on 16-05-2026.
//

import SwiftUI

struct WeeklyBarChartData: Equatable {
    enum BarStyle: Equatable {
        case normal
        case empty
        case highlight
    }

    struct DayBar: Equatable, Identifiable {
        let id: String
        let label: String
        let minutes: Int
        let style: BarStyle
    }

    let bars: [DayBar]
    let maxMinutes: Int
    let selectedDayId: String?
}

extension WeeklyBarChartData {
    static let preview = WeeklyBarChartData(
        bars: [
            .init(id: "Mon", label: "Mon", minutes: 29, style: .normal),
            .init(id: "Tue", label: "Tue", minutes: 60, style: .normal),
            .init(id: "Wed", label: "Wed", minutes: 0,  style: .empty),
            .init(id: "Thu", label: "Thu", minutes: 60, style: .normal),
            .init(id: "Fri", label: "Fri", minutes: 53, style: .normal),
            .init(id: "Sat", label: "Sat", minutes: 22, style: .normal),
            .init(id: "Sun", label: "Sun", minutes: 0,  style: .highlight),
        ],
        maxMinutes: 60,
        selectedDayId: "Sun"
    )

    static let preview_empty = WeeklyBarChartData(
        bars: (0..<7).map { idx in
            let labels = ["Mon","Tue","Wed","Thu","Fri","Sat","Sun"]
            return .init(id: labels[idx], label: labels[idx], minutes: 0, style: .empty)
        },
        maxMinutes: 60,
        selectedDayId: nil
    )
}

struct WeeklyBarChart: View {
    let data: WeeklyBarChartData
    var yAxisLabels: [String] = ["1h", "45m", "30m", "15m", "0"]
    var chartHeight: CGFloat = 126
    var barWidth: CGFloat = 24
    var barCornerRadius: CGFloat = 5
    var barSpacing: CGFloat = 18
    var dayChipSpacing: CGFloat = 8

    var animatesOnAppear: Bool = true
    var animationResponse: Double = 0.5
    var animationDamping: Double = 0.75
    var staggerDelay: Double = 0.08

    @State private var animateOn: Bool = false

    private let yAxisFont = AppFont.custom(size: 10, weight: .regular, relativeTo: .caption2)
    private let dayLabelFont = AppFont.custom(size: 11, weight: .regular, relativeTo: .caption2)

    private let gridLineColor   = Color.black.opacity(0.2)
    private let axisLabelColor  = Color(hex: "#3c3c3c")
    private let highlightText   = Color(hex: "#1b96ed")
    private let highlightChipBg = Color(hex: "#b0d3f5").opacity(0.4)

    private let barNormalColor    = Color(hex: "#394cff")
    private let barEmptyColor     = Color(hex: "#d8dce6")
    private let barHighlightColor = Color(hex: "#f25b8c")

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            yAxis
            VStack(spacing: 8) {
                chartBody
                dayChips
            }
        }
        .onAppear {
            guard animatesOnAppear else { animateOn = true; return }
            animateOn = false
            DispatchQueue.main.async { animateOn = true }
        }
        .onChange(of: data) { _, _ in
            animateOn = false
            DispatchQueue.main.async { animateOn = true }
        }
    }

    private var yAxis: some View {
        VStack(alignment: .trailing, spacing: 0) {
            ForEach(Array(yAxisLabels.enumerated()), id: \.offset) { idx, label in
                Text(label)
                    .font(yAxisFont)
                    .foregroundStyle(axisLabelColor)
                if idx < yAxisLabels.count - 1 { Spacer(minLength: 0) }
            }
        }
        .frame(height: chartHeight)
    }

    private var chartBody: some View {
        ZStack(alignment: .bottom) {
            gridLines
            HStack(alignment: .bottom, spacing: barSpacing) {
                ForEach(Array(data.bars.enumerated()), id: \.element.id) { index, bar in
                    RoundedRectangle(cornerRadius: barCornerRadius)
                        .fill(barColor(for: bar.style))
                        .frame(
                            width: barWidth,
                            height: barHeight(for: bar.minutes) * (animateOn ? 1 : 0)
                        )
                        .animation(animation(for: index), value: animateOn)
                }
            }
        }
        .frame(height: chartHeight, alignment: .bottom)
    }

    private func animation(for index: Int) -> Animation {
        .spring(response: animationResponse, dampingFraction: animationDamping)
            .delay(Double(index) * staggerDelay)
    }

    private var gridLines: some View {
        VStack(spacing: 0) {
            ForEach(0..<yAxisLabels.count, id: \.self) { idx in
                Rectangle()
                    .fill(gridLineColor)
                    .frame(maxWidth: .infinity)
                    .frame(height: 0.5)
                if idx < yAxisLabels.count - 1 { Spacer(minLength: 0) }
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: chartHeight)
    }

    private var dayChips: some View {
        HStack(spacing: dayChipSpacing) {
            ForEach(data.bars) { bar in
                dayChip(for: bar)
                    .frame(width: barWidth + 12)
            }
        }
    }

    @ViewBuilder
    private func dayChip(for bar: WeeklyBarChartData.DayBar) -> some View {
        let isSelected = bar.id == data.selectedDayId
        Text(bar.label)
            .font(dayLabelFont)
            .foregroundStyle(isSelected ? highlightText : axisLabelColor)
            .padding(.vertical, 2)
            .padding(.horizontal, isSelected ? 8 : 0)
            .background {
                if isSelected {
                    RoundedRectangle(cornerRadius: 8).fill(highlightChipBg)
                }
            }
    }

    private func barColor(for style: WeeklyBarChartData.BarStyle) -> Color {
        switch style {
        case .normal:    return barNormalColor
        case .empty:     return barEmptyColor
        case .highlight: return barHighlightColor
        }
    }

    private func barHeight(for minutes: Int) -> CGFloat {
        guard data.maxMinutes > 0 else { return 6 }
        let raw = chartHeight * CGFloat(minutes) / CGFloat(data.maxMinutes)
        return max(raw, 6)
    }
}

#Preview("Weekly bar chart") {
    VStack(spacing: 24) {
        WeeklyBarChart(data: .preview)
        WeeklyBarChart(data: .preview_empty)
    }
    .padding(24)
    .background(Color(hex: "#f5f5f7"))
}
