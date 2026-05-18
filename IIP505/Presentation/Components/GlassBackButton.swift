import SwiftUI

struct GlassBackButton: View {
    let action: () -> Void
    var tint: Color = .white.opacity(0.25)
    var iconName: String = "chevron.left"
    var iconColor: Color = .white
    var size: CGFloat = 40

    var body: some View {
        Button(action: action) {
            Image(systemName: iconName)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(iconColor)
                .frame(width: size, height: size)
                .glassBackButtonEffect(tint: tint)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Glass Effect Modifier

private extension View {
    @ViewBuilder
    func glassBackButtonEffect(tint: Color) -> some View {
        if #available(iOS 26.0, *) {
            self.glassEffect(
                .regular.tint(tint).interactive(),
                in: .circle
            )
        } else {
            self
                .background(Circle().fill(.ultraThinMaterial))
                .background(Circle().fill(tint))
                .overlay(
                    Circle().stroke(
                        LinearGradient(
                            colors: [
                                .white.opacity(0.8),
                                .white.opacity(0.0),
                                .white.opacity(0.4),
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
                )
        }
    }
}

// MARK: - Preview

#Preview {
    ZStack {
        LinearGradient(
            colors: [Color(hex: "1a3a5c"), Color(hex: "0d1f33")],
            startPoint: .top,
            endPoint: .bottom
        )
        .ignoresSafeArea()

        VStack(spacing: 24) {
            Text("On dark background")
                .foregroundStyle(.white)
            GlassBackButton(action: {})

            Text("Custom tint")
                .foregroundStyle(.white)
            GlassBackButton(action: {}, tint: Color.blue.opacity(0.3))
        }
    }
}
