import SwiftUI

struct CompletedLessonButton: View {
    let action: () -> Void
    let baseColor = Color(hex: "EFAA28")
    let iconColor = Color.white

    var body: some View {
        Button {
            action()
        } label: {
            Image(systemName: "megaphone.fill")
                .font(.system(size: 32, weight: .bold))
                .foregroundColor(iconColor)
                .rotationEffect(.degrees(-25))
                .frame(width: 80, height: 80)
                .chatBubbleGlowStyle()
        }
        .buttonStyle(BouncyButtonStyle())
    }
}

extension View {
    @ViewBuilder
    func completedLessonStyle(tint: Color) -> some View {
        self
            .background(
                Circle().fill(tint)
            )
            .overlay(
                Circle()
                    .strokeBorder(
                        LinearGradient(
                            stops: [
                                .init(
                                    color: .white.opacity(0.8),
                                    location: 0.0
                                ),
                                .init(
                                    color: .white.opacity(0.0),
                                    location: 0.5
                                ),
                                .init(
                                    color: .white.opacity(0.5),
                                    location: 1.0
                                ),
                            ],
                            startPoint: UnitPoint(x: 0.2, y: 0),
                            endPoint: UnitPoint(x: 0.8, y: 1)
                        ),
                        lineWidth: 3
                    )
            )

            // 4. SHADOW: Gắn bóng cho toàn bộ khối này
            .shadow(color: tint.opacity(0.6), radius: 16, x: 0, y: 6)
    }
}

extension View {
    func chatBubbleGlowStyle() -> some View {
        self
            .background(
                Circle()
                    .fill(Color(hex: "1D94E7"))
                    .shadow(color: Color("F4FEFF"),radius: 2, x: 0, y: 2)
                
            )
            // Viền màu trắng sắc nét bọc quanh hình tròn trong
            .overlay(
                Circle()
                    .strokeBorder(Color.white, lineWidth: 2)
            )
            // Quầng sáng mờ (Halo) bên ngoài có kích thước đúng 104x104 theo Figma
            .background(
                Circle()
                    .fill(Color(hex: "9CD4FB").opacity(0.5))
                    .frame(width: 104, height: 104)
            )
            // Ép frame ngoài cùng là 104x104 để SwiftUI tính toán layout chuẩn xác
            .frame(width: 104, height: 104)
    }
}

extension View {
    func lockedLessonStyle() -> some View {
        self
            .background(
                Circle()
                    .fill(Color.white)
            )
            .shadow(color: Color.black.opacity(0.08), radius: 16, x: 0, y: 6)
    }
}


struct BouncyButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 1.15 : 1.0)
            .animation(
                .spring(response: 0.3, dampingFraction: 0.6),
                value: configuration.isPressed
            )
    }
}

#Preview {
    ZStack {
        Color(red: 0.95, green: 0.97, blue: 0.98)
            .ignoresSafeArea()

        CompletedLessonButton {
            print("Button tapped!")
        }
    }
}
