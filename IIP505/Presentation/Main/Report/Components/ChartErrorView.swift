//
//  ChartErrorView.swift
//  IIP505
//
//  Created by QuangDV1 on 2/6/26.
//

import SwiftUI

struct ChartErrorView: View {
    let message: String
    let onRetry: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            Image("img_chart_error")
                .resizable()
                .scaledToFit()
                .frame(width: 80, height: 80)

            VStack(spacing: 4) {
                Text("Couldn't load chart")
                    .font(
                        AppFont.custom(
                            size: 16,
                            weight: .bold,
                            relativeTo: .headline
                        )
                    )
                    .foregroundStyle(Color(hex: "#0a0a0a"))

                Text("Something went wrong while loading your data")
                    .font(
                        AppFont.custom(
                            size: 12,
                            weight: .medium,
                            relativeTo: .caption
                        )
                    )
                    .foregroundStyle(Color(hex: "#4a5565"))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 16)
            }

            Button(action: onRetry) {
                Text("Try Again")
                    .font(
                        AppFont.custom(
                            size: 12,
                            weight: .semibold,
                            relativeTo: .caption
                        )
                    )
                    .foregroundStyle(.white)
                    .padding(.vertical, 15)
                    .padding(.horizontal, 30)
                    .background(
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .fill(
                                Color(hex: "#3ea5ef")
                                    .shadow(
                                        .inner(
                                            color: Color(hex: "F4FEFF").opacity(
                                                0.4
                                            ),
                                            radius: 2,
                                            x: -2,
                                            y: -2
                                        )
                                    )
                                    .shadow(
                                        .inner(
                                            color: Color(hex: "1A90E5").opacity(
                                                0.6
                                            ),
                                            radius: 10,
                                            x: 3,
                                            y: 6
                                        )
                                    )
                                    .shadow(
                                        .inner(
                                            color: .white.opacity(0.5),
                                            radius: 24,
                                            x: -12,
                                            y: -8
                                        )
                                    )
                            )
                    )
                    .shadow(
                        color: Color(hex: "0094FF").opacity(0.4),
                        radius: 6,
                        x: 0,
                        y: 2
                    )
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 20)
        .padding(.horizontal, 16)
        .background(cardBackground)
    }

    private var cardBackground: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(.ultraThinMaterial)
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color(hex: "E8F4FD").opacity(0.9))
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

#Preview {
    ZStack {
        Color(hex: "#f5f5f7").ignoresSafeArea()
        ChartErrorView(message: "Network error") {}
            .padding(24)
    }
}
