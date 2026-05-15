import SwiftUI

struct AdaptiveLearningPathSheetContent: View {
    var body: some View {
        VStack(spacing: 12) {
            VStack(spacing: 12) {
                FeatureCard(
                    icon: "ic_clipboard",
                    title: "You speak, AI listens",
                    description:
                        "Every session, AI tracks your accuracy, fluency, and response speed."
                )

                FeatureCard(
                    icon: "ic_path_adjust",
                    title: "Path adjusts automatically",
                    description:
                        "Doing well → harder lessons. Struggling → targeted drills first. Content depends on how you do today"
                )

                FeatureCard(
                    icon: "ic_chart_bar",
                    title: "Always at your edge",
                    description:
                        "Not too easy, not too hard. The AI finds your sweet spot every session."
                )
            }
            .padding(.horizontal, 20)

            MainButton(action: { print("Tapped") }) {
                HStack(spacing: 8) {
                    Text("Got it — let's go")
                        .font(AppFont.custom(size: 16, weight: .semibold, relativeTo: .title2))
                        .foregroundStyle(.white)
                    Image("ic_rocket")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 20, height: 20)
                }
                .frame(maxWidth: .infinity)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
    }
}

private struct FeatureCard: View {
    let icon: String
    let title: String
    let description: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(icon)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 24, height: 24)

                Text(title)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(Color(red: 0.19, green: 0.19, blue: 0.19))
                    .tracking(-0.4)
            }

            Text(description)
                .font(.system(size: 14))
                .foregroundStyle(Color(red: 0.35, green: 0.35, blue: 0.35))
                .tracking(-0.4)
                .lineSpacing(2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(.white.opacity(0.5))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(.white, lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 4)
    }
}

#Preview {
    ZStack {
        Color.white.ignoresSafeArea()
        VStack {
            Spacer()
            AdaptiveLearningPathSheetContent()
        }
    }
}
