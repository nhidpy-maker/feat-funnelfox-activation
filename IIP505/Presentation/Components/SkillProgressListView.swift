import SwiftUI

struct SkillProgress: Identifiable {
    let id = UUID()
    let name: String
    let value: Double
    let color: Color
}

extension SkillProgress {
    /// Fixed-shape placeholder items used with `.redacted(reason: .placeholder)`
    /// while the real dashboard data is loading.
    static let placeholders: [SkillProgress] = [
        .init(name: "Pronunciation",   value: 60, color: Color(hex: "9272F2")),
        .init(name: "Fluency",         value: 75, color: Color(hex: "F46906")),
        .init(name: "Grammar",         value: 50, color: Color(hex: "18CFD6")),
        .init(name: "Vocabulary",      value: 80, color: Color(hex: "F66BA7")),
        .init(name: "Task Completion", value: 40, color: Color(hex: "42CE0F")),
    ]
}

struct SkillProgressListView: View {
    let skills: [SkillProgress]

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(skills.enumerated()), id: \.element.id) { index, skill in
                SkillProgressRow(skill: skill, index: index)
            }
        }
    }
}

// MARK: - Row

private struct SkillProgressRow: View {
    let skill: SkillProgress
    let index: Int

    @State private var animatedValue: CGFloat = 0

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
                        .frame(width: geo.size.width * animatedValue / 100)
                }
            }
            .frame(height: 6)

            Text(String(format: "%.0f", skill.value))
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Color(red: 0.07, green: 0.07, blue: 0.07))
                .frame(width: 24, alignment: .trailing)
        }
        .frame(height: 30)
        .onAppear {
            withAnimation(.easeOut(duration: 0.6).delay(Double(index) * 0.08)) {
                animatedValue = CGFloat(skill.value)
            }
        }
    }
}

// MARK: - Preview

#Preview {
    SkillProgressListView(skills: [
        SkillProgress(name: "Pronounciation", value: 20, color: Color(hex: "9272F2")),
        SkillProgress(name: "Fluency", value: 50, color: Color(hex: "F46906")),
        SkillProgress(name: "Grammar", value: 100, color: Color(hex: "18CFD6")),
        SkillProgress(name: "Vocabulary", value: 70, color: Color(hex: "F66BA7")),
    ])
    .padding(20)
}
