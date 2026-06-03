//
//  ChartLoadingView.swift
//  IIP505
//
//  Created by QuangDV1 on 2/6/26.
//

import SwiftUI

struct ChartLoadingView: View {

    var body: some View {
        HStack(spacing: 20) {
            CircularRingSpinner(
                color: Color(hex: "#3ea5ef"),
                lineWidth: 3,
                size: 22
            )
            Text("Loading chart...")
                .font(
                    AppFont.custom(
                        size: 12,
                        weight: .medium,
                        relativeTo: .caption
                    )
                )
                .foregroundStyle(Color(hex: "#4a5565"))
        }
        .frame(maxWidth: .infinity, minHeight: 160)
        .padding(.vertical, 12)
        .padding(.horizontal, 16)
        .background(cardBackground)
    }

    private var cardBackground: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(.ultraThinMaterial)
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color(hex: "#e8f4fd").opacity(0.65))
        }
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        stops: [
                            .init(color: .white, location: 0.0),
                            .init(color: .white.opacity(0), location: 0.5),
                            .init(color: .white.opacity(0.5), location: 1.0),
                        ],
                        startPoint: .topTrailing,
                        endPoint: .bottomLeading
                    ),
                    lineWidth: 2
                )
        )
    }
}

/// Rotation is driven by `TimelineView(.animation)` (time-based) instead of a
/// `@State` toggle + `.animation(...)`. This makes it immune to ancestor implicit
/// `.animation(_:value:)` modifiers (e.g. the chart cards in `ReportView`), which
/// would otherwise capture and re-interpolate the rotation, making it stutter/bounce.
private struct CircularRingSpinner: View {
    let color: Color
    var lineWidth: CGFloat = 3
    var size: CGFloat = 22
    /// Seconds per full revolution.
    var period: Double = 0.9

    var body: some View {
        TimelineView(.animation) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            let angle = (t.truncatingRemainder(dividingBy: period) / period) * 360

            ZStack {
                // Faded track
                Circle()
                    .stroke(color.opacity(0.2), lineWidth: lineWidth)
                // Spinning arc
                Circle()
                    .trim(from: 0, to: 0.3)
                    .stroke(
                        color,
                        style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                    )
                    .rotationEffect(.degrees(angle))
            }
            .frame(width: size, height: size)
        }
    }
}

#Preview {
    ZStack {
        Color(hex: "#f5f5f7").ignoresSafeArea()
        ChartLoadingView()
            .padding(24)
    }
}
