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
            // Header: Title + Score Circle
            HStack(alignment: .center,spacing: 20) {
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

            // Skill Progress Bars
            VStack(spacing: 0) {
                ForEach(skills) { skill in
                    SkillProgressRow(skill: skill)
                }
            }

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

// MARK: - Score Circle

private struct ScoreCircle: View {
    let score: Int

    private var progress: Double { Double(score) / 100.0 }
    private var scoreColor: Color { Color(red: 0.09, green: 0.83, blue: 0.56) }

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color(red: 0.81, green: 0.84, blue: 0.92), lineWidth: 3)

            Circle()
                .trim(from: 0, to: progress)
                .stroke(scoreColor, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                .rotationEffect(.degrees(-90))

            Text("\(score)")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(scoreColor)
        }
    }
}

// MARK: - Skill Progress

struct SkillProgress: Identifiable {
    let id = UUID()
    let name: String
    let value: Int
    let color: Color
}

private struct SkillProgressRow: View {
    let skill: SkillProgress

    var body: some View {
        HStack(spacing: 8) {
            Text(skill.name)
                .font(.system(size: 12))
                .foregroundStyle(Color(red: 0.15, green: 0.15, blue: 0.15))
                .frame(width: 90, alignment: .leading)

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color(red: 0.81, green: 0.84, blue: 0.92))

                    RoundedRectangle(cornerRadius: 4)
                        .fill(skill.color)
                        .frame(width: geo.size.width * CGFloat(skill.value) / 100)
                }
            }
            .frame(height: 6)

            Text("\(skill.value)")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Color(red: 0.07, green: 0.07, blue: 0.07))
                .frame(width: 24, alignment: .trailing)
        }
        .frame(height: 30)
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
