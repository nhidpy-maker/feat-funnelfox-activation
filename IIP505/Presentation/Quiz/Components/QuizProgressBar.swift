//
//  QuizProgressBar.swift
//  IIP505
//
//  Created by Tran Anh Quan on 13-05-2026.
//

import SwiftUI

struct QuizProgressBar: View {
    var isShowDot: Bool = true
    let total: Int
    let currentIndex: Int
    let timeText: String
    let timeProgress: Double
    let onClose: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(4)
            }
            .buttonStyle(.plain)

            Spacer()

            if isShowDot {
                HStack(spacing: 4) {
                    ForEach(0..<max(total, 1), id: \.self) { index in
                        Capsule()
                            .fill(index <= currentIndex
                                  ? AppColor.Quiz.progressActive
                                  : AppColor.Quiz.progressInactive.opacity(0.47))
                            .frame(height: 4)
                    }
                }

                Spacer()

                timerView
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 8)
    }

    private var timerView: some View {
        Text(timeText)
            .font(AppFont.custom(size: 14, weight: .medium, relativeTo: .footnote))
            .monospacedDigit()
            .foregroundStyle(.white)
            .shadow(color: .black.opacity(0.35), radius: 10.5, x: 0, y: 2)
            .padding(.horizontal, 12)
            .padding(.vertical, 4)
            .background {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color(red: 168/255, green: 168/255, blue: 168/255, opacity: 0.3))

                        Rectangle()
                            .fill(Color(red: 168/255, green: 168/255, blue: 168/255, opacity: 0.5))
                            .frame(width: geo.size.width * max(0, min(1, timeProgress)))
                            .animation(.linear(duration: 1), value: timeProgress)
                    }
                    .clipShape(Capsule())
                }
            }
            .overlay {
                Capsule()
                    .stroke(
                        LinearGradient(
                            stops: [
                                .init(color: .white, location: 0),
                                .init(color: .white.opacity(0), location: 0.5),
                                .init(color: .white.opacity(0.5), location: 1),
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            }
    }
}

#Preview {
    ZStack {
        Color(red: 18/255, green: 38/255, blue: 70/255).ignoresSafeArea()
        QuizProgressBar(isShowDot: true, total: 5, currentIndex: 0, timeText: "02:00", timeProgress: 0.6, onClose: {})
    }
}
