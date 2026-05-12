import Combine
import SwiftUI

struct AutoStartButton: View {
    let timeRemaining: Int
    let totalTime: Double
    var onFinished: (() -> Void)?

    // Progress fills from 0 → 1 as time counts down
    private var progress: CGFloat {
        CGFloat(1.0 - (Double(timeRemaining) / totalTime))
    }

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "play.fill")
                .font(.system(size: 16))
            Text("Auto-start Conversation in \(timeRemaining)")
                .font(
                    AppFont.custom(
                        size: 13,
                        weight: .medium,
                        relativeTo: .footnote
                    )
                )
        }
        .foregroundColor(.white)
        .padding(.horizontal, 24)
        .padding(.vertical, 12)
        .background {
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(.black.opacity(0.4))
                    .overlay(
                        Capsule()
                            .fill(.ultraThinMaterial)
                    )

                GeometryReader { geo in
                    Capsule()
                        .fill(Color.white.opacity(0.2))
                        .frame(width: geo.size.width * progress)
                        .animation(.easeInOut(duration: 0.8), value: progress)
                }
            }
            .clipShape(Capsule())
        }
        .modifier(GlassEffectModifier())
    }
}

private struct GlassEffectModifier: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content.glassEffect(.regular.interactive(), in: .capsule)
        } else {
            content
        }
    }
}

#Preview {
    ZStack {
        Image(systemName: "photo.artframe")
            .resizable()
            .scaledToFill()
            .ignoresSafeArea()

        AutoStartButton(timeRemaining: 3, totalTime: 5)
    }
}
