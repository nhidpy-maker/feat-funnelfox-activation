import SwiftUI

struct CompletedLessonButton: View {
    let action: () -> Void
    let baseColor = Color(hex: "1D94E7")
    let iconColor = Color.white
    let auraColor = Color(hex: "9CD4FB").opacity(0.5)

    var body: some View {
        Button {
            action()
        } label: {
            Image(systemName: "megaphone.fill")
                .font(.system(size: 32, weight: .bold))
                .foregroundColor(iconColor)
                .rotationEffect(.degrees(-25))
                .frame(width: 80, height: 80)
                .chatBubbleGlowStyle(tintColor: baseColor, auraColor: auraColor)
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
    func chatBubbleGlowStyle(tintColor: Color, auraColor: Color) -> some View {
        self
            // Lớp 1: Hình tròn màu chính
            .background(
                Circle()
                    .fill(
                            RadialGradient(
                                colors: [
                                    tintColor,
                                    Color(hex: "FFFFFF").opacity(0.5),
                                ],
                                center: .center,
                                startRadius: 20,
                                endRadius: 80
                            )
                        
                    )
                    // Nếu muốn nút nổi lên, hãy dùng bóng đổ màu đen/xám mờ, ĐỪNG dùng màu trắng
                    .shadow(color: Color.black.opacity(0.15), radius: 4, x: 0, y: 2)
            )
            // Lớp 2: Vệt sáng bên trong (Inner Highlight)
            .overlay(
                Circle()
                    .strokeBorder(
                        LinearGradient(
                            colors: [
                                .white.opacity(0.8),// Sáng rực ở góc trên-trái
                                .white.opacity(0.6),
                                .white.opacity(0.8)// TRONG SUỐT ở góc dưới-phải (Quan trọng!)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 3 // Để 1.5 sẽ cho cảm giác tinh tế hơn
                    )
            )
            // Lớp 3: Quầng sáng mờ (Halo) bọc ngoài cùng (104x104)
            // Mẹo: Dùng chính tintColor nhưng giảm opacity để Halo luôn đồng màu với nút
            .background(
                Circle()
                    .fill(auraColor)
                    .frame(width: 104, height: 104)
            )
            // Ép frame cho toàn bộ cục này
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
