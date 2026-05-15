import SwiftUI

struct CompletedLessonButton: View {
    let icon: String
    let assessment: AssessmentLevel
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(icon)
                .resizable()
                .frame(width: 36, height: 36)
                .foregroundColor(.white)
                .frame(width: 80, height: 80)
                .completedLessonStyle(tint: assessment.color)
        }
        .buttonStyle(BouncyButtonStyle())
    }
}

struct OngoingLessonButton: View {
    let icon: String
    let action: () -> Void

    private let baseColor = Color(hex: "1D94E7")
    private let auraColor = Color(hex: "9CD4FB")

    var body: some View {
        Button(action: action) {
            Image(icon)
                .resizable()
                .frame(width: 24, height: 26)
                .foregroundColor(.white)
                .frame(width: 80, height: 80)
                .ongoingLessonStyle(tint: baseColor, aura: auraColor)
        }
        .buttonStyle(BouncyButtonStyle())
        .background(
            OngoingAuraRipple(color: auraColor)
        )
    }
}

struct LockedLessonButton: View {
    let icon: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(icon)
                .resizable()
                .frame(width: 24, height: 32)
                .foregroundColor(.white)
                .frame(width: 80, height: 80)
                .lockedLessonStyle()
        }
        .buttonStyle(.plain)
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
            .shadow(color: tint.opacity(0.6), radius: 8, x: 0, y: 6)
    }
}

extension View {
    @ViewBuilder
    func ongoingLessonStyle(tint: Color, aura: Color) -> some View {
        self
            .background(
                Circle()
                    .fill(
                        tint
                            .shadow(.inner(color: .white.opacity(0.5), radius: 12, x: -12, y: -8))
                            .shadow(.inner(color: .white.opacity(0.6), radius: 5, x: 3, y: 6))
                            .shadow(.inner(color: .white.opacity(0.4), radius: 3, x: -2, y: -2))
                )
            )
            .overlay(
                Circle()
                    .strokeBorder(
                        LinearGradient(
                            stops: [
                                .init(color: .white.opacity(0.8), location: 0.0),
                                .init(color: .white.opacity(0.0), location: 0.5),
                                .init(color: .white.opacity(0.5), location: 1.0),
                            ],
                            startPoint: UnitPoint(x: 0.2, y: 0),
                            endPoint: UnitPoint(x: 0.8, y: 1)
                        ),
                        lineWidth: 2
                    )
            )
    }
}

private struct OngoingAuraRipple: View {
    let color: Color
    var duration: Double = 2
    var maxScale: CGFloat = 1.4
    var peakOpacity: Double = 0.9
    var ringWidth: CGFloat = 14
    var blurRadius: CGFloat = 8

    var body: some View {
        TimelineView(.animation) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            let progress = (t / duration).truncatingRemainder(dividingBy: 1.0)

            Circle()
                .stroke(color, lineWidth: ringWidth)
                .blur(radius: blurRadius)
                .scaleEffect(1.0 + CGFloat(progress) * (maxScale - 1.0))
                .opacity(sin(progress * .pi) * peakOpacity)
        }
    }
}

extension View {
    @ViewBuilder
    func lockedLessonStyle() -> some View {
        self
            .background(
                Circle()
                    .fill(Color.white)
            )
            .shadow(color: Color.black.opacity(0.05), radius: 6, x: 0, y: 6)
    }
}

struct BouncyButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        BouncyContent(configuration: configuration)
    }
}

private struct BouncyContent: View {
    let configuration: BouncyButtonStyle.Configuration
    @State private var isHolding = false

    var body: some View {
        if #available(iOS 26.0, *) {
            configuration.label
                .glassEffect(.regular.interactive())
        } else {
            let active = isHolding || configuration.isPressed
            configuration.label
                .scaleEffect(active ? 1.15 : 1.0)
                .animation(.spring(response: 0.3, dampingFraction: 0.6), value: active)
                .simultaneousGesture(
                      DragGesture(minimumDistance: 0)
                      .onChanged { _ in isHolding = true }
                      .onEnded   { _ in isHolding = false }
                 )
        }
        // `onLongPressGesture(minimumDuration: 0, onPressingChanged:)` tracks finger
        // down/up without claiming the touch as a drag, so the Button's native
        // tap action still fires on iOS 26 (unlike simultaneousGesture+DragGesture).
        
    }
}

#Preview {
    ZStack {
        Color(red: 0.95, green: 0.97, blue: 0.98)
            .ignoresSafeArea()

        VStack(spacing: 32) {
            HStack(spacing: 24) {
                CompletedLessonButton(icon: "ic_lesson_star", assessment: .good)   { print("good") }
                CompletedLessonButton(icon: "ic_lesson_star", assessment: .medium) { print("medium") }
                CompletedLessonButton(icon: "ic_lesson_star", assessment: .bad)    { print("bad") }
            }
            OngoingLessonButton(icon: "ic_lesson_play") { print("ongoing") }
            LockedLessonButton(icon: "ic_lesson_locked") { print("locked") }
        }
    }
}
