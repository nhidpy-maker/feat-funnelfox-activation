// EnglishTutor/Onboarding/Renderers/LearningPathRenderer.swift
import SwiftUI

/// "Your plan is ready, $Name!" — Figma node 1600:11120. The production
/// design is a long scrolling snake of lesson nodes with status pills,
/// concluded by a "See my first lesson" CTA. v1 ships a deliberately
/// simple stub: title + supporting subtitle + a small mock node row +
/// the brand pill. The real path is generated server-side and wired in
/// a later milestone.
struct LearningPathRenderer: View {
    let learningPath: LearningPath
    let onAdvance: () -> Void

    init(learningPath: LearningPath, onAdvance: @escaping () -> Void) {
        self.learningPath = learningPath
        self.onAdvance = onAdvance
    }

    /// Stagger entry — title, subtitle, then the starting-point card
    /// each spring in. The starting-point card scales up from 0.85 so
    /// it lands with the same "chart draw-in" energy as the Report
    /// tab's score circle.
    @State private var revealed: Bool = false
    @State private var cardScale: CGFloat = 0.85

    var body: some View {
        ZStack {
            OnboardingBackground().ignoresSafeArea()
            VStack(spacing: 20) {
                Spacer().frame(height: 24)
                Text("Your plan is ready!")
                    .font(AppTheme.Font.display(24, .bold))
                    .foregroundStyle(.black)
                    .opacity(revealed ? 1 : 0)
                    .offset(y: revealed ? 0 : 18)
                    .animation(OnboardingMotion.entrySpring, value: revealed)
                Text("96% of learners notice real improvement within their first 7 days.")
                    .font(AppTheme.Font.body(14))
                    .foregroundStyle(OnboardingPalette.bodyMuted)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
                    .opacity(revealed ? 1 : 0)
                    .offset(y: revealed ? 0 : 18)
                    .animation(
                        OnboardingMotion.entrySpring
                            .delay(OnboardingMotion.stagger(for: 1)),
                        value: revealed
                    )
                startingPointCard
                    .padding(.horizontal, 24)
                    .scaleEffect(cardScale)
                    .opacity(revealed ? 1 : 0)
                Spacer()
                OnboardingCTAButton("See my first lesson") { onAdvance() }
                    .padding(.horizontal, 24)
                    .padding(.bottom, 24)
                    .opacity(revealed ? 1 : 0)
                    .offset(y: revealed ? 0 : 18)
                    .animation(
                        OnboardingMotion.entrySpring
                            .delay(OnboardingMotion.stagger(for: 3)),
                        value: revealed
                    )
            }
        }
        .task {
            print("[LearningPath] received \(learningPath.lessons.count) lessons:")
            for lesson in learningPath.lessons {
                print("  [\(lesson.order)] \(lesson.lessonRef) — level=\(lesson.level), phase=\(lesson.phase ?? "-"), context=\(lesson.context ?? "-"), topic=\(lesson.topic ?? "-"), scenario=\(lesson.scenarioTitle ?? "-")")
            }
            print("[LearningPath] checkpoints (\(learningPath.checkpoints.count)):")
            for checkpoint in learningPath.checkpoints {
                print("  @lesson \(checkpoint.atLesson) — \(checkpoint.type): \"\(checkpoint.message)\"")
            }
            try? await Task.sleep(nanoseconds: 50_000_000)
            revealed = true
            // Bouncier spring (response 0.55, damping 0.55) for the
            // starting-point card so it lands like Home's target-card
            // pop — visible scale-up rather than a smooth ease.
            withAnimation(
                .spring(response: 0.55, dampingFraction: 0.55)
                    .delay(OnboardingMotion.stagger(for: 2))
            ) {
                cardScale = 1.0
            }
        }
    }

    /// Test hook — drives the `onAdvance` callback without needing to host
    /// the view in a simulator.
    func advance() { onAdvance() }

    /// Mirrors the "Starting point — Simple greetings (A1)" pill at the
    /// top of the Figma path. Reads from `learningPath.first3Details.first`.
    /// Block B's VM only mounts this view once submission succeeded, so the
    /// path is guaranteed to be present; first lesson may still be absent
    /// if the backend returns no `first3Details` (rare).
    private var startingPointCard: some View {
        let first = learningPath.first3Details.first
        let title = first?.scenarioTitle ?? "Simple greetings"
        let level = first?.level ?? "A1"
        return HStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(Color(hex: 0x4FD89A))
                    .frame(width: 32, height: 32)
                Image(systemName: "play.fill")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(.white)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text("Starting point")
                    .font(AppTheme.Font.body(12, .medium))
                    .foregroundStyle(OnboardingPalette.bodyMuted)
                Text("\(title) (\(level))")
                    .font(AppTheme.Font.body(15, .bold))
                    .foregroundStyle(OnboardingPalette.titleDark)
            }
            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color.white.opacity(0.7))
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(Color.white, lineWidth: 1)
                )
                .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 2)
        )
    }
}
