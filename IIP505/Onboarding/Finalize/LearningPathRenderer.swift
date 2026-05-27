// EnglishTutor/Onboarding/Renderers/LearningPathRenderer.swift
import SwiftUI

/// "Your plan is ready, $Name!" — Figma node 1600:11120. Title + subtitle
/// stagger in at the top, the full serpentine of generated lessons scrolls
/// in the middle (`OnboardingLearningPathView` handles its own draw-in
/// animation), and "See my first lesson" anchors the bottom.
struct LearningPathRenderer: View {
    let learningPath: LearningPath
    let onAdvance: () -> Void

    init(learningPath: LearningPath, onAdvance: @escaping () -> Void) {
        self.learningPath = learningPath
        self.onAdvance = onAdvance
    }

    /// Stagger entry — title, subtitle, path, CTA each spring in.
    @State private var revealed: Bool = false

    var body: some View {
        ZStack {
            OnboardingBackground().ignoresSafeArea()
            VStack(spacing: 16) {
                ScrollView {
                    Text(titleText)
                        .font(AppTheme.Font.display(24, .bold))
                        .foregroundStyle(.black)
                        .multilineTextAlignment(.center)
                        .opacity(revealed ? 1 : 0)
                        .offset(y: revealed ? 0 : 18)
                        .animation(OnboardingMotion.entrySpring, value: revealed)
                    Text("99% of learners notice real improvement within their first 7 days.")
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
                    OnboardingLearningPathView(
                        lessons: learningPath.lessons,
                        checkpoints: learningPath.checkpoints,
                        currentCefr: learningPath.user.currentCefr,
                        targetCefr: learningPath.user.targetCefr
                    )
                    .frame(maxHeight: .infinity)
                    .opacity(revealed ? 1 : 0)
                    .animation(
                        OnboardingMotion.entrySpring
                            .delay(OnboardingMotion.stagger(for: 2)),
                        value: revealed
                    )
                    
                    Spacer(minLength: 200)
                }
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
        }
    }

    /// Test hook — drives the `onAdvance` callback without needing to host
    /// the view in a simulator.
    func advance() { onAdvance() }

    /// Two-line greeting when a name is available, single line otherwise.
    private var titleText: String {
        if let name = learningPath.user.name, !name.isEmpty {
            return "Your plan is ready,\n\(name)!"
        }
        return "Your plan is ready!"
    }
}
