import SwiftUI

struct LessonLoadingView: View {
    var title: String = "One moment please..."
    var subtitle: String = "Loading your lesson"

    var body: some View {
        ZStack {
            Image("bg_quiz")
                .resizable()
                .scaledToFill()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .ignoresSafeArea()

            GeometryReader { proxy in
                Image("img_robot")
                    .resizable()
                    .scaledToFit()
                    .frame(width: proxy.size.width * 0.70)
                    .blur(radius: 24)
                    .opacity(0.55)
                    .position(
                        x: proxy.size.width / 2,
                        y: proxy.size.height * 0.65
                    )
            }

            VStack(spacing: 24) {
                LoadingArcSpinner()
                    .frame(width: 64, height: 64)

                VStack(spacing: 8) {
                    Text(title)
                        .font(AppFont.custom(size: 16, weight: .regular, relativeTo: .body))
                        .foregroundStyle(.white.opacity(0.85))

                    Text(subtitle)
                        .font(AppFont.custom(size: 24, weight: .bold, relativeTo: .title))
                        .foregroundStyle(.white)
                }
            }
        }
    }
}

private struct LoadingArcSpinner: View {
    @State private var rotation: Double = 0

    var body: some View {
        Circle()
            .trim(from: 0, to: 0.75)
            .stroke(
                AngularGradient(
                    colors: [.clear, Color(red: 0.4, green: 0.8, blue: 1.0)],
                    center: .center
                ),
                style: StrokeStyle(lineWidth: 4, lineCap: .round)
            )
            .rotationEffect(.degrees(rotation))
            .onAppear {
                withAnimation(.linear(duration: 1).repeatForever(autoreverses: false)) {
                    rotation = 360
                }
            }
    }
}

#Preview {
    LessonLoadingView()
}
