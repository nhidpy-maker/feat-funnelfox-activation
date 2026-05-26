import SwiftUI

struct LessonReportCardView: View {
    let title: String
    let category: String
    let subCategory: String
    let overallScore: Double
    let skills: [SkillProgress]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            LessonReportCardHeaderView(
                title: title,
                subCategory: subCategory,
                category: category,
                overallScore: overallScore
            )

            SkillProgressListView(skills: skills)
        }
        .padding(16)
        .liquidGlassCardModifier(cornerRadius: 16, opacity: 0.4)
    }
}
// MARK: - Preview

struct LiquidGlassCardModifier: ViewModifier {
    var cornerRadius: CGFloat
    var opacity: Double

    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content
                .glassEffect(.regular, in: .rect(cornerRadius: cornerRadius))
        } else {
            content
                .background(Color.white.opacity(opacity))
                .clipShape(RoundedRectangle(cornerRadius: cornerRadius))
                .overlay(
                    RoundedRectangle(cornerRadius: cornerRadius)
                        .stroke(
                            LinearGradient(
                                stops: [
                                    .init(
                                        color: .white,
                                        location: 0.0
                                    ),
                                    .init(
                                        color: .white.opacity(0.0),
                                        location: 0.5
                                    ),
                                    .init(
                                        color: .white,
                                        location: 1.0
                                    ),
                                ],
                                startPoint: UnitPoint(x: 0.2, y: 0),
                                endPoint: UnitPoint(x: 0.8, y: 1)
                            ),
                            lineWidth: 1
                        )
                )
                .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 4)
        }
    }
}

extension View {
    func liquidGlassCardModifier(cornerRadius: CGFloat, opacity: Double) -> some View {
        self.modifier(LiquidGlassCardModifier(cornerRadius: cornerRadius, opacity: opacity))
    }
}

#Preview {
    ZStack {
        Color(red: 0.93, green: 0.95, blue: 0.97).ignoresSafeArea()

        LessonReportCardView(
            title: "First Day at the Office",
            category: "Introduction",
            subCategory: "HR phone Screen",
            overallScore: 80,
            skills: [
                SkillProgress(name: "Pronounciation", value: 20, color: Color(hex: "9272F2")),
                SkillProgress(name: "Fluency", value: 50, color: Color(hex: "F46906")),
                SkillProgress(name: "Grammar", value: 100, color: Color(hex: "18CFD6")),
                SkillProgress(name: "Vocabulary", value: 70, color: Color(hex: "F66BA7")),
                SkillProgress(name: "Task Compeletion", value: 70, color: Color(hex: "42CE0F")),
                SkillProgress(name: "Register", value: 70, color: Color(hex: "F66BF4"))
            ]
        )
        .padding(20)
    }
}
