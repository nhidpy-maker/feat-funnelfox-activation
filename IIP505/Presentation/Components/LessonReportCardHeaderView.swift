import SwiftUI

struct LessonReportCardHeaderView: View {
    let title: String
    let subCategory: String
    let category: String
    let overallScore: Double

    var body: some View {
        HStack(alignment: .center, spacing: 20) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(Color(red: 0.14, green: 0.14, blue: 0.14))
                    .tracking(-0.4)

                Text(subCategory)
                    .font(.system(size: 14))
                    .foregroundStyle(Color(red: 0.45, green: 0.45, blue: 0.45))
                    .tracking(-0.4)

                Text(category)
                    .font(.system(size: 14))
                    .foregroundStyle(Color(red: 0.45, green: 0.45, blue: 0.45))
                    .tracking(-0.4)
            }

            Spacer()

            ScoreCircle(score: overallScore)
                .frame(width: 48, height: 48)
        }
    }
}

// MARK: - Score Circle

private struct ScoreCircle: View {
    let score: Double

    @State private var animatedProgress: Double = 0

    private var targetProgress: Double { score / 100.0 }
    private var scoreColor: Color {
        switch score {
        case 70...:    return Color(hex: "17D38F")
        case 50..<70:  return Color(hex: "F5A623")
        default:       return Color(hex: "EA4B4B")
        }
    }

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color(red: 0.81, green: 0.84, blue: 0.92), lineWidth: 3)

            Circle()
                .trim(from: 0, to: animatedProgress)
                .stroke(scoreColor, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                .rotationEffect(.degrees(-90))

            Text(String(format: "%.1f", score))
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(scoreColor)
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.8)) {
                animatedProgress = targetProgress
            }
        }
    }
}

// MARK: - Preview

#Preview {
    LessonReportCardHeaderView(
        title: "First Day at the Office",
        subCategory: "HR Phone Screen",
        category: "Introduction",
        overallScore: 80
    )
    .padding(20)
}
