import SwiftUI

struct NextLessonCard: View {
    let title: String
    let category: String
    let subCategory: String
    var label: String = "Next lesson"
    var showsLessonInfo: Bool = true

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(label)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(AppColor.NextLesson.label)
                .tracking(-0.4)

            if showsLessonInfo {
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(AppColor.NextLesson.title)

                    HStack(spacing: 6) {
                        Text(category)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(AppColor.NextLesson.category)

                        Circle()
                            .fill(AppColor.NextLesson.subCategory)
                            .frame(width: 3, height: 3)

                        Text(subCategory)
                            .font(.system(size: 11))
                            .foregroundStyle(AppColor.NextLesson.subCategory)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background {
            ZStack {
                BackdropBlurView(radius: 35)
                RoundedRectangle(cornerRadius: 16)
                    .fill(
                        LinearGradient(
                            stops: [
                                .init(color: AppColor.NextLesson.gradientStart, location: 0.62),
                                .init(color: AppColor.NextLesson.gradientMid,   location: 0.77),
                                .init(color: AppColor.NextLesson.gradientEnd,   location: 0.90),
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
            }
            .clipShape(RoundedRectangle(cornerRadius: 16))
        }
        .overlay {
            RoundedRectangle(cornerRadius: 16)
                .stroke(
                    LinearGradient(
                        stops: [
                            .init(color: AppColor.NextLesson.border,                location: 0),
                            .init(color: AppColor.NextLesson.border.opacity(0.2),   location: 0.5),
                            .init(color: AppColor.NextLesson.border.opacity(0.5),   location: 1),
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1.5
                )
        }
        .shadow(color: AppColor.NextLesson.shadow.opacity(0.2), radius: 14, x: 0, y: 6)
    }
}

// MARK: - Preview

#Preview {
    ZStack {
        Color(hex: "c8dff0").ignoresSafeArea()

        NextLessonCard(
            title: "First Day at the Office",
            category: "Job Hunting",
            subCategory: "HR Phone Screen"
        )
        .padding(20)
    }
}
