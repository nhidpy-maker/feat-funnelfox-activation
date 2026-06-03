//
//  QualityScoreChart.swift
//  IIP505
//
//  Created by Tran Anh Quan on 16-05-2026.
//

import SwiftUI
import Charts

struct QualityScorePoint: Identifiable, Equatable {
    let id: UUID
    let day: Int
    let score: Double

    init(id: UUID = UUID(), day: Int, score: Double) {
        self.id = id
        self.day = day
        self.score = score
    }
}

struct QualityScoreLegendItem: Identifiable, Equatable {
    let id: UUID
    let title: String
    let color: Color
    var isEnabled: Bool

    init(id: UUID = UUID(), title: String, color: Color, isEnabled: Bool = true) {
        self.id = id
        self.title = title
        self.color = color
        self.isEnabled = isEnabled
    }
}

struct QualityScoreChartData: Equatable {
    let title: String
    let periodLabel: String
    let points: [QualityScorePoint]
    let legendItems: [QualityScoreLegendItem]
}

extension QualityScoreChartData {
    static let preview: QualityScoreChartData = {
        let raw: [Double] = [
            12, 14, 13, 16, 14, 13, 15, 18,
            22, 28, 35, 42, 48, 52, 55, 58,
            60, 62, 63, 65, 66, 66, 68, 69,
            68, 70, 71, 70, 72, 74
        ]
        let points = raw.enumerated().map { idx, value in
            QualityScorePoint(day: idx + 1, score: value)
        }
        return QualityScoreChartData(
            title: "Quality Score",
            periodLabel: "Last 30 days",
            points: points,
            legendItems: [
                .init(title: "Your score", color: Color(hex: "#3ea5ef"))
            ]
        )
    }()
}

struct QualityScoreChart: View {
    let data: QualityScoreChartData
    var onPeriodTap: (() -> Void)? = nil

    var primaryColor: Color   = Color(hex: "#3ea5ef")
    var titleColor: Color     = Color(hex: "#202020")
    var subtitleColor: Color  = Color(hex: "#878787")
    var axisLabelColor: Color = Color(hex: "#3c3c3c")
    var legendTextColor: Color = Color(hex: "#313131")
    var gridColor: Color      = Color.black.opacity(0.2)
    var chartHeight: CGFloat  = 135
    var yAxisMax: Double      = 100
    var yAxisStops: [Double]  = [0, 20, 40, 60, 80, 100]
    var animatesOnAppear: Bool = true
    var animationDuration: Double = 0.7

    @State private var animateOn: Bool = false

    private let titleFont   = AppFont.custom(size: 16, weight: .bold,    relativeTo: .headline)
    private let periodFont  = AppFont.custom(size: 12, weight: .regular, relativeTo: .caption)
    private let axisFont    = AppFont.custom(size: 10, weight: .regular, relativeTo: .caption2)
    private let legendFont  = AppFont.custom(size: 11, weight: .regular, relativeTo: .caption2)

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            header
            chartArea
                .padding(.vertical, 8)
            legendView
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(cardBackground)
        .onAppear {
            guard animatesOnAppear else { animateOn = true; return }
            animateOn = false
            DispatchQueue.main.async {
                withAnimation(.easeOut(duration: animationDuration)) {
                    animateOn = true
                }
            }
        }
        .onChange(of: data) { _, _ in
            animateOn = false
            DispatchQueue.main.async {
                withAnimation(.easeOut(duration: animationDuration)) {
                    animateOn = true
                }
            }
        }
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 0) {
            Text(data.title)
                .font(titleFont)
                .foregroundStyle(titleColor)
                .kerning(-0.4)
            Spacer(minLength: 8)
            if let onPeriodTap {
                Button(action: onPeriodTap) {
                    HStack(spacing: 4) {
                        Text(data.periodLabel)
                            .font(periodFont)
                            .foregroundStyle(subtitleColor)
                            .kerning(-0.4)
                        Image(systemName: "chevron.down")
                            .font(.system(size: 9, weight: .semibold))
                            .foregroundStyle(subtitleColor)
                    }
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var chartArea: some View {
        Chart {
            ForEach(data.points) { point in
                AreaMark(
                    x: .value("Day", point.day),
                    y: .value("Score", animateOn ? point.score : 0)
                )
                .interpolationMethod(.catmullRom)
                .foregroundStyle(
                    LinearGradient(
                        colors: [primaryColor.opacity(0.55), primaryColor.opacity(0.02)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )

                LineMark(
                    x: .value("Day", point.day),
                    y: .value("Score", animateOn ? point.score : 0)
                )
                .interpolationMethod(.catmullRom)
                .foregroundStyle(primaryColor)
                .lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
            }

            if let last = data.points.last {
                PointMark(
                    x: .value("Day", last.day),
                    y: .value("Score", animateOn ? last.score : 0)
                )
                .foregroundStyle(primaryColor)
                .symbolSize(64)
            }
        }
        .chartYScale(domain: 0...yAxisMax)
        .chartYAxis {
            AxisMarks(position: .leading, values: yAxisStops) { _ in
                AxisGridLine()
                    .foregroundStyle(gridColor)
                AxisValueLabel()
                    .font(axisFont)
                    .foregroundStyle(axisLabelColor)
            }
        }
        .chartXAxis(.hidden)
        .frame(height: chartHeight)
    }

    private var legendView: some View {
        HStack(spacing: 16) {
            ForEach(data.legendItems) { item in
                HStack(spacing: 8) {
                    Circle()
                        .fill(item.color)
                        .frame(width: 8, height: 8)
                    Text(item.title)
                        .font(legendFont)
                        .foregroundStyle(legendTextColor)
                }
                .opacity(item.isEnabled ? 1 : 0.4)
            }
        }
        .frame(maxWidth: .infinity, alignment: .center)
        .padding(.horizontal, 10)
        .padding(.vertical, 4)
    }

    private var cardBackground: some View {
        RoundedRectangle(cornerRadius: 16, style: .continuous)
            .fill(Color.white.opacity(0.4))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            stops: [
                                .init(color: .white,              location: 0.0),
                                .init(color: .white.opacity(0.0), location: 0.5),
                                .init(color: .white,              location: 1.0)
                            ],
                            startPoint: .topTrailing,
                            endPoint: .bottomLeading
                        ),
                        lineWidth: 1
                    )
            )
            .shadow(color: Color.black.opacity(0.05), radius: 14, x: 0, y: 4)
    }
}

#Preview("Quality Score") {
    ZStack {
        Color(hex: "#f5f5f7").ignoresSafeArea()
        QualityScoreChart(data: .preview, onPeriodTap: {})
            .padding(24)
    }
}
