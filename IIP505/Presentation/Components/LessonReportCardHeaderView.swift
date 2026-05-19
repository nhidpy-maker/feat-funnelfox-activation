import SwiftUI

struct LessonReportCardHeaderView: View {
    let title: String
    let subCategory: String
    let category: String
    let overallScore: Int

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
    let score: Int

    @State private var animatedProgress: Double = 0

    private var targetProgress: Double { Double(score) / 100.0 }
    private var scoreColor: Color { Color(red: 0.09, green: 0.83, blue: 0.56) }

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color(red: 0.81, green: 0.84, blue: 0.92), lineWidth: 3)

            Circle()
                .trim(from: 0, to: animatedProgress)
                .stroke(scoreColor, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                .rotationEffect(.degrees(-90))

            Text("\(score)")
                .font(.system(size: 16, weight: .semibold))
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
