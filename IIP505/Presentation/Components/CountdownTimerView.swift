//
//  CountdownTimerView.swift
//  IIP505
//
//  Created by MacMini0054 on 18/5/26.
//

import Foundation
import SwiftUI

struct CountdownTimerView: View {
    enum Mode: Equatable {
        case normal
        case oneMinute
        case thirtySeconds
    }

    let totalDuration: Int
    let isRunning: Bool
    var onFinished: (() -> Void)? = nil

    @State private var remainingSec: Int
    @State private var tickTask: Task<Void, Never>?
    @State private var isPulsing = false
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let font: Font = .system(
        size: 14,
        weight: .semibold,
        design: .rounded
    )

    init(totalDuration: Int, isRunning: Bool, onFinished: (() -> Void)? = nil) {
        self.totalDuration = totalDuration
        self.isRunning = isRunning
        self.onFinished = onFinished
        _remainingSec = State(initialValue: totalDuration)
    }

    var body: some View {
        ZStack {
            LiquidGlassContainer(primaryColor: containerPrimary) {
                Text("00:00")
                    .font(font)
                    .monospacedDigit()
                    .opacity(0)
            }

            GeometryReader { proxy in
                Capsule()
                    .fill(fillColor)
                    .frame(width: proxy.size.width * progress)
                    .frame(
                        maxWidth: .infinity,
                        maxHeight: .infinity,
                        alignment: .leading
                    )
            }
            .clipShape(Capsule())
            .allowsHitTesting(false)

            Text(formattedTime)
                .font(font)
                .foregroundStyle(.white)
                .monospacedDigit()
        }
        .fixedSize()
        .opacity(pulseOpacity)
        .animation(.easeInOut(duration: 0.3), value: mode)
        .animation(.linear(duration: 1), value: progress)
        .onAppear {
            syncTick()
            syncPulse()
        }
        .onChange(of: isRunning) { _, _ in syncTick() }
        .onChange(of: totalDuration) { _, newValue in
            remainingSec = newValue
            syncTick()
        }
        .onChange(of: mode) { _, _ in syncPulse() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active, mode == .thirtySeconds {
                syncPulse()
            }
        }
        .onDisappear { tickTask?.cancel() }
        .accessibilityLabel("Time remaining \(formattedTime)")
    }

    private var mode: Mode {
        switch remainingSec {
        case ...30: return .thirtySeconds
        case 31...60: return .oneMinute
        default: return .normal
        }
    }

    private var containerPrimary: Color {
        switch mode {
        case .normal: return Color(hex: "A8A8A8")
        case .oneMinute, .thirtySeconds:
            return Color(hex: "A5780E").opacity(0.5)
        }
    }

    private var fillColor: Color {
        switch mode {
        case .normal: return Color.white.opacity(0.35)
        case .oneMinute, .thirtySeconds:
            return Color(hex: "C8943C").opacity(0.85)
        }
    }

    private var progress: Double {
        guard totalDuration > 0 else { return 0 }
        let elapsed = totalDuration - remainingSec
        return min(1.0, max(0.0, Double(elapsed) / Double(totalDuration)))
    }

    private var formattedTime: String {
        let clamped = max(0, remainingSec)
        return String(format: "%02d:%02d", clamped / 60, clamped % 60)
    }

    private var pulseOpacity: Double {
        guard mode == .thirtySeconds, !reduceMotion else { return 1.0 }
        return isPulsing ? 0.55 : 1.0
    }

    private func syncTick() {
        tickTask?.cancel()
        guard isRunning, remainingSec > 0 else { return }
        tickTask = Task { @MainActor in
            while !Task.isCancelled, remainingSec > 0 {
                try? await Task.sleep(for: .seconds(1))
                guard !Task.isCancelled else { return }
                remainingSec -= 1
                if remainingSec <= 0 {
                    remainingSec = 0
                    onFinished?()
                    return
                }
            }
        }
    }

    private func syncPulse() {
        guard mode == .thirtySeconds, !reduceMotion else {
            stopPulse()
            return
        }
        isPulsing = false
        withAnimation(.easeInOut(duration: 1).repeatForever(autoreverses: true))
        {
            isPulsing = true
        }
    }

    private func stopPulse() {
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) {
            isPulsing = false
        }
    }
}

#Preview("Normal — fresh start") {
    ZStack {
        Color.gray.opacity(0.7).ignoresSafeArea()
        CountdownTimerView(totalDuration: 120, isRunning: false)
    }
}

#Preview("Warning — near end") {
    ZStack {
        Color.gray.opacity(0.7).ignoresSafeArea()
        CountdownTimerView(totalDuration: 30, isRunning: false)
    }
}

#Preview("Live demo — 75s") {
    ZStack {
        Color.gray.opacity(0.7).ignoresSafeArea()
        CountdownTimerView(totalDuration: 61, isRunning: true) {
            print("Finished")
        }
    }
}
