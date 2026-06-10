//
//  CheckpointCelebrationOverlay.swift
//  IIP505
//
//  Home v2 — overlay ăn mừng khi về Home vừa đạt một checkpoint mới.
//  Dim nền + tia sáng (sunburst) spotlight + thẻ checkpoint phóng to + số "CHECKPOINT 0X" + nút X.
//  Figma: https://www.figma.com/design/FSbG2FIBhHsCxSv7wmGnwh/iOS-English-App?node-id=3572-13871
//

import SwiftUI

struct CheckpointCelebrationOverlay: View {
    let celebration: CheckpointCelebration
    var onDismiss: () -> Void

    /// Lái toàn bộ animation vào: dim mờ dần, cụm thẻ phóng to, sunburst nở ra.
    @State private var appeared = false
    /// Góc quay liên tục của tia sáng (bắt đầu khi đã hiện).
    @State private var sunburstAngle: Double = 0

    // MARK: Palette (one-off theo Figma — theo tiền lệ Color(hex:) trong CheckPoint.swift)
    private let dimColor      = Color(hex: "1A1E21")
    private let creamFill     = Color(hex: "F6F2E2")
    private let creamDash     = Color(hex: "D2B980")
    private let messageColor  = Color(hex: "444444")
    private let numberFill    = Color(hex: "B8C1F5")
    private let numberInk     = Color(hex: "0C112A")
    private let gold = LinearGradient(
        colors: [Color(hex: "C59826"), Color(hex: "EDC217"), Color(hex: "FFDA45")],
        startPoint: .leading,
        endPoint: .trailing
    )

    var body: some View {
        ZStack {
            // Nền dim — tap để đóng (= tap nút X), theo spec dismiss = X hoặc nền.
            dimColor
                .opacity(appeared ? 0.5 : 0)
                .ignoresSafeArea()
                .contentShape(Rectangle())
                .onTapGesture(perform: dismiss)
                .accessibilityHidden(true)

            VStack(spacing: 28) {
                ZStack {
                    SunburstView()
                        .frame(width: 360, height: 360)
                        .rotationEffect(.degrees(sunburstAngle))
                        .scaleEffect(appeared ? 1 : 0.6)
                        .opacity(appeared ? 1 : 0)
                        .allowsHitTesting(false)

                    celebrationCards
                        .scaleEffect(appeared ? 1 : 0.5)
                        .opacity(appeared ? 1 : 0)
                }

                closeButton
                    .opacity(appeared ? 1 : 0)
            }
            .padding(.horizontal, 24)
        }
        .onAppear(perform: runAppearAnimations)
    }

    // MARK: - Cards

    private var celebrationCards: some View {
        HStack(spacing: 6) {
            checkpointCard
            numberCard
        }
        // Phóng to thật sự so với bong bóng tĩnh v1 (~128pt) — đây là khoảnh khắc "thành tựu".
        .frame(maxWidth: 360)
    }

    /// Thẻ kem: nhãn "NEW CHECKPOINT" gradient vàng + câu chúc mừng + pin trang trí.
    private var checkpointCard: some View {
        ZStack(alignment: .topTrailing) {
            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 0) {
                    Text("NEW")
                        .font(AppFont.custom(size: 30, weight: .bold, relativeTo: .largeTitle))
                    Text("CHECKPOINT")
                        .font(AppFont.custom(size: 17, weight: .bold, relativeTo: .title3))
                        .tracking(0.5)
                }
                .foregroundStyle(gold)
                .shadow(color: Color(hex: "8A5A00").opacity(0.18), radius: 0.5, y: 1)

                Text(celebration.message)
                    .font(AppFont.custom(size: 15, weight: .semibold, relativeTo: .subheadline))
                    .foregroundStyle(messageColor)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            // Pin định vị — gợi nhắc minh hoạ bản đồ trong Figma, dùng asset sẵn có.
            Image("ic_location")
                .resizable()
                .scaledToFit()
                .frame(width: 46, height: 46)
                .rotationEffect(.degrees(8))
                .shadow(color: .black.opacity(0.12), radius: 4, y: 3)
                .offset(x: 6, y: -10)
        }
        .padding(16)
        .frame(minHeight: 150)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(creamFill)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(creamDash, style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
                .padding(7)
        )
    }

    /// Thẻ số: "CHECKPOINT 0X" trên nền tím nhạt, viền đứt trắng.
    private var numberCard: some View {
        VStack(spacing: 2) {
            Text("CHECKPOINT")
                .font(AppFont.custom(size: 12, weight: .bold, relativeTo: .caption))
                .tracking(0.5)
            Text(celebration.formattedNumber)
                .font(AppFont.custom(size: 32, weight: .bold, relativeTo: .largeTitle))
                .monospacedDigit()
        }
        .foregroundStyle(numberInk)
        .frame(width: 104)
        .frame(maxHeight: .infinity)
        .padding(.vertical, 16)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(numberFill)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(Color.white.opacity(0.7), style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
                .padding(7)
        )
        .fixedSize(horizontal: true, vertical: false)
    }

    // MARK: - Close

    private var closeButton: some View {
        Button(action: dismiss) {
            Image(systemName: "xmark")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 40, height: 40)
                .background(Circle().fill(Color.white.opacity(0.22)))
                .overlay(Circle().strokeBorder(Color.white.opacity(0.35), lineWidth: 1))
        }
        .accessibilityLabel("Close celebration")
    }

    // MARK: - Animation / actions

    private func runAppearAnimations() {
        withAnimation(.spring(response: 0.55, dampingFraction: 0.7)) {
            appeared = true
        }
        // Tia sáng quay chậm, liên tục — chuyển động "ăn mừng" duy nhất, giữ phần còn lại tĩnh.
        withAnimation(.linear(duration: 40).repeatForever(autoreverses: false)) {
            sunburstAngle = 360
        }
    }

    private func dismiss() {
        // Đóng tức thì; HomeView dùng transition + animation(value:) để fade overlay ra.
        onDismiss()
    }
}

/// Tia sáng (sunburst) vẽ bằng code — không phụ thuộc asset bitmap.
/// Các nan tam giác toả ra từ tâm, gradient vàng ấm, mờ dần ở rìa.
private struct SunburstView: View {
    var rayCount: Int = 16

    var body: some View {
        Canvas { context, size in
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            let radius = max(size.width, size.height)
            let halfAngle = (.pi / Double(rayCount)) * 0.5

            for i in 0..<rayCount {
                let base = (Double(i) / Double(rayCount)) * 2 * .pi
                var path = Path()
                path.move(to: center)
                path.addLine(to: point(from: center, radius: radius, angle: base - halfAngle))
                path.addLine(to: point(from: center, radius: radius, angle: base + halfAngle))
                path.closeSubpath()
                context.fill(path, with: .color(Color(hex: "FFD86B").opacity(0.5)))
            }
        }
        // Làm mềm tâm + mờ rìa để các nan tan vào nền dim thay vì cắt cứng.
        .mask {
            RadialGradient(
                colors: [.white, .white.opacity(0.85), .clear],
                center: .center,
                startRadius: 20,
                endRadius: 175
            )
        }
        .blur(radius: 1.5)
    }

    private func point(from center: CGPoint, radius: CGFloat, angle: Double) -> CGPoint {
        CGPoint(x: center.x + radius * cos(angle), y: center.y + radius * sin(angle))
    }
}

#Preview {
    ZStack {
        Image("home_bg").resizable().scaledToFill().ignoresSafeArea()
        CheckpointCelebrationOverlay(
            celebration: CheckpointCelebration(
                id: "5",
                number: 5,
                message: "Fast track: 2x fluency speed starts here",
                type: .pathProgress
            ),
            onDismiss: {}
        )
    }
}
