import SwiftUI

struct LessonReportCardView: View {
    let title: String
    let category: String
    let subCategory: String
    let overallScore: Int
    let skills: [SkillProgress]
    let summaryItems: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            LessonReportCardHeaderView(
                title: title,
                subCategory: subCategory,
                category: category,
                overallScore: overallScore
            )

            SkillProgressListView(skills: skills)

            // Summary Card
            SummaryCard(items: summaryItems)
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

// MARK: - Summary Card

private struct SummaryCard: View {
    let items: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Image("ic_clipboard")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 18, height: 18)

                Text("Summarized")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(Color(red: 0.19, green: 0.19, blue: 0.19))
                    .tracking(-0.4)
            }

            VStack(alignment: .leading, spacing: 0) {
                ForEach(items, id: \.self) { item in
                    Text(item)
                        .font(.system(size: 12))
                        .foregroundStyle(Color(red: 0.35, green: 0.35, blue: 0.35))
                        .tracking(-0.4)
                        .lineSpacing(2)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(
            Color.white.opacity(0.6)
                .background(.ultraThinMaterial)
        )
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(.white, lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 4)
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
            ],
            summaryItems: [
                "✓ Used \"however\" naturally — that's a B2 connector",
                "✓ Faster responses — 3.8s avg, down from 5.2s last time",
                "✓ Longest session yet — 142 words spoken",
            ]
        )
        .padding(20)
    }
}
