//
//  ScoreView.swift
//  IIP505
//
//  Created by QuangDV1 on 25/5/26.
//

import SwiftUI

struct ScoreView: View {
    let score: Double
    var size: CGFloat = 100
    let onTooltipTap: () -> Void
    
    @State private var revealed: Bool = false
    @State private var animatedScore: Int = 0

    private var scoreInt: Int { Int(score) }

    var body: some View {
        VStack {
            ZStack {
                Circle()
                    .stroke(Color(hex: "CAD7F7"), lineWidth: 5)

                Circle()
                    .trim(from: 0, to: revealed ? CGFloat(score) / 100 : 0)
                    .stroke(
                        Color(hex: "16D38E"),
                        style: StrokeStyle(lineWidth: 5, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .animation(.easeInOut(duration: 1.2), value: revealed)

                Text("\(animatedScore)")
                    .font(
                        AppFont.custom(
                            size: 18,
                            weight: .bold,
                            relativeTo: .title3
                        )
                    )
                    .foregroundStyle(Color(hex: "16D38E"))
                    .monospacedDigit()
                    .contentTransition(
                        .numericText(value: Double(animatedScore))
                    )
            }
            .frame(width: size, height: size)

            HStack(spacing: 5) {
                Text("Your score")
                    .font(
                        AppFont.custom(
                            size: 14,
                            weight: .regular,
                            relativeTo: .caption2
                        )
                    )
                    .foregroundStyle(Color(hex: "11AA72"))
                Button(action: onTooltipTap) {
                    Image("ic_home_more_info")
                        .font(.system(size: 12))
                        .foregroundStyle(AppColor.textSecondary)
                }
            }
        }
        // id: scoreInt → chạy lại khi điểm async load xong (dashboard ban đầu nil → 0).
        // Không re-run thì số kẹt ở 0 dù API đã trả điểm thật (LS-03).
        .task(id: scoreInt) {
            animatedScore = 0
            revealed = false   // reset arc để animate lại từ 0 khi score đổi
            try? await Task.sleep(for: .milliseconds(50))
            revealed = true

            guard scoreInt > 0 else { return }
            let totalSteps = max(1, scoreInt / 2)
            let stepDelay = Duration.nanoseconds(
                1_200_000_000 / UInt64(totalSteps)
            )
            for _ in 0..<totalSteps {
                try? await Task.sleep(for: stepDelay)
                animatedScore = min(scoreInt, animatedScore + 2)
            }
            animatedScore = scoreInt
        }
    }
}

#Preview {
    VStack(spacing: 32) {
        ScoreView(score: 80, onTooltipTap: {})
        ScoreView(score: 45, onTooltipTap: {})
        ScoreView(score: 100, onTooltipTap: {})
    }
    .padding()
}
