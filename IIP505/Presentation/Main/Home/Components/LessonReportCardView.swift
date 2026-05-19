import SwiftUI

struct LessonReportCardView: View {
    let title: String
    let category: String
    let subCategory: String
    let overallScore: Int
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
        .background(
            Color(red: 0.91, green: 0.96, blue: 0.99).opacity(0.9)
                .background(.ultraThinMaterial)
        )
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(.white, lineWidth: 2)
        )
    }
}
// MARK: - Preview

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
