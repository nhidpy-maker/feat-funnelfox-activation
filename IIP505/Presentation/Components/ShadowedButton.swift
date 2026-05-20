import SwiftUI

extension View {
    @ViewBuilder
    func `if`<Transform: View>(
        _ condition: Bool,
        transform: (Self) -> Transform
    ) -> some View {
        if condition {
            transform(self)
        } else {
            self
        }
    }
}

private struct PulseModel: Identifiable {
    let id = UUID()
}

private struct PulseRing: View {
    let color: Color
    let cornerRadius: CGFloat
    @State private var animate = false

    var body: some View {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            .fill(color)
            .opacity(animate ? 0 : 0.45)
            .scaleEffect(animate ? 2.6 : 1.0)
            .blur(radius: animate ? 3 : 0)
            .onAppear {
                withAnimation(.linear(duration: 2.5)) {
                    animate = true
                }
            }
    }
}

private struct ShadowedButtonStyle: ButtonStyle {
    let background: Color
    let cornerRadius: CGFloat
    let isHolding: Bool

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
    }

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(20)
            .background(
                shape
                    .fill(
                        background.setInnerShadow(
                            [
                                ShadowConfig(
                                    color: .white.opacity(0.5),
                                    radius: 3.5,
                                    x: -2.37,
                                    y: -2.37
                                ),
                                ShadowConfig(
                                    color: .white.opacity(0.6),
                                    radius: 5.92,
                                    x: 3.55,
                                    y: 7.11
                                ),
                                ShadowConfig(
                                    color: .white.opacity(0.5),
                                    radius: 14.21,
                                    x: -14.21,
                                    y: -9.47
                                ),
                            ]
                        )

                    )
                    .shadow(
                        color: background.opacity(0.5),
                        radius: 10,
                        x: 0,
                        y: 8,
                    )
            )
    }
}

struct ShadowedButton<Content: View>: View {
    let content: Content
    let background: Color
    let cornerRadius: CGFloat
    let onClick: () -> Void
    var onLongPress: (() -> Void)? = nil
    var onLongPressRelease: (() -> Void)? = nil
    var longPressDuration: Double = 0.5
    var holdingBackground: Color? = nil

    @State private var isHolding: Bool = false
    @State private var pulseScale: CGFloat = 1.0
    @State private var pulseRings: [PulseModel] = []
    @State private var pressTask: Task<Void, Never>? = nil

    init(
        background: Color,
        cornerRadius: CGFloat = 10,
        onClick: @escaping () -> Void,
        onLongPress: (() -> Void)? = nil,
        onLongPressRelease: (() -> Void)? = nil,
        longPressDuration: Double = 0.5,
        holdingBackground: Color? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.background = background
        self.cornerRadius = cornerRadius
        self.onClick = onClick
        self.onLongPress = onLongPress
        self.onLongPressRelease = onLongPressRelease
        self.longPressDuration = longPressDuration
        self.holdingBackground = holdingBackground
        self.content = content()
    }

    private var effectiveBackground: Color {
        isHolding ? (holdingBackground ?? background) : background
    }

    var body: some View {
        ZStack {
            if cornerRadius >= 30 {
                TimelineView(
                    .animation(minimumInterval: 0.7, paused: !isHolding)
                ) { timeline in
                    ZStack {
                        ForEach(pulseRings) { pulse in
                            PulseRing(
                                color: holdingBackground ?? background,
                                cornerRadius: cornerRadius + 10
                            )
                            .id(pulse.id)
                        }
                    }
                    .onChange(of: timeline.date) { _, _ in
                        guard isHolding else { return }
                        let pulse = PulseModel()
                        pulseRings.append(pulse)
                        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
                            pulseRings.removeAll { $0.id == pulse.id }
                        }
                    }
                }

                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                effectiveBackground.opacity(0.3),
                                effectiveBackground.opacity(0.05),
                                effectiveBackground.opacity(0.0),
                            ],
                            center: .center,
                            startRadius: 30,
                            endRadius: 60
                        )
                    )
                    .scaleEffect(isHolding ? 1.35 : 0.9)
                    .animation(
                        isHolding
                            ? .spring(response: 0.4, dampingFraction: 0.6)
                            : .easeOut(duration: 0.2),
                        value: isHolding
                    )
                    .scaleEffect(pulseScale)
            }

            Button(action: onClick) {
                content
            }.buttonStyle(
                ShadowedButtonStyle(
                    background: effectiveBackground,
                    cornerRadius: cornerRadius,
                    isHolding: isHolding,
                )
            )
            .animation(.easeInOut(duration: 0.4), value: isHolding)
            .if(onLongPress != nil) { view in
                view.simultaneousGesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { _ in
                            guard !isHolding && pressTask == nil else { return }

                            pressTask = Task {
                                do {
                                    try await Task.sleep(
                                        nanoseconds: UInt64(
                                            longPressDuration * 1_000_000_000
                                        )
                                    )

                                    if !Task.isCancelled {
                                        await MainActor.run {
                                            isHolding = true
                                            startPulse()
                                            onLongPress?()
                                        }
                                    }
                                } catch {}
                            }
                        }
                        .onEnded { _ in
                            pressTask?.cancel()
                            pressTask = nil

                            if isHolding {
                                isHolding = false
                                stopPulse()
                                onLongPressRelease?()
                            }
                        }
                )
            }
        }

    }

    private func startPulse() {
        pulseScale = 1.0
        withAnimation(
            .easeInOut(duration: 1.2)
                .repeatForever(autoreverses: true)
        ) {
            pulseScale = 1.08
        }
    }

    private func stopPulse() {
        withAnimation(.easeOut(duration: 0.2)) {
            pulseScale = 1.0
        }
    }
}

#Preview("Icon button") {
    ShadowedButton(
        background: Color(hex: "3EA5EF"),
        cornerRadius: 40,
        onClick: {},
        onLongPress: { print("Recording started...") },
        onLongPressRelease: { print("Recording stopped") }
    ) {
        Image("ic_micro")
    }
}

#Preview("Text button") {
    ShadowedButton(
        background: Color(hex: "3EA5EF"),
        cornerRadius: 30,
        onClick: {}
    ) {
        Text("I'm ready — start now!")
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
    }
}
