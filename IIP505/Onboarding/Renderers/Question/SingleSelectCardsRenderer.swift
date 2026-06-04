// EnglishTutor/Onboarding/Renderers/Question/SingleSelectCardsRenderer.swift
import SwiftUI
import Observation

/// Vertical card list — Figma q16 ("latest result"). Each card shows a big
/// CEFR label ("A1", "B2", …) at the top + a row of three score-system
/// columns (IELTS / TOEIC / TOEFL). Tap = auto-commit.
///
/// Also used as a v1 carrier for the OB-question_07 transition screen,
/// which has a single option = "Continue" (and no labeled rows). When the
/// `options` count is 1 and `rows` is empty we render the option as a
/// full-width CTA pill instead of a card; that keeps the schema simple
/// without us having to introduce an `.info` input variant.
struct SingleSelectCardsRenderer: View {
    let input: SingleSelectCardsInput
    let onCommit: (AnswerValue) -> Void
    let ctaText: String
    let heroImageUrl: String?
    @State private var state = CardsState()
    @State private var revealed: Bool = false
    @State private var overscrollTop: CGFloat = 0
    @State private var overscrollBottom: CGFloat = 0
    @State private var pulseScale: CGFloat = 1.0

    init(input: SingleSelectCardsInput,
         onCommit: @escaping (AnswerValue) -> Void,
         ctaText: String = "Continue",
         heroImageUrl: String? = nil,
         initialAnswer: AnswerValue? = nil) {
        self.input = input
        self.onCommit = onCommit
        self.ctaText = ctaText
        self.heroImageUrl = heroImageUrl
        // Seed selection from a previously committed answer so navigating
        // back to this screen restores the user's prior pick.
        let seeded = CardsState()
        if case .single(let v) = initialAnswer { seeded.selectedValue = v }
        _state = State(initialValue: seeded)
    }

    var selectedValue: String? {
        get { state.selectedValue }
        nonmutating set { state.selectedValue = newValue }
    }

    /// True when the input is an info-screen carrier (single option, no rows).
    private var isInfoScreen: Bool {
        input.options.count == 1 && input.options.first?.rows.isEmpty == true
    }

    var body: some View {
        if isInfoScreen, let single = input.options.first {
            // Info / transition screen — title rendered by the
            // QuestionRenderer above; we fill the middle with a hero
            // mascot image and pin the CTA at the bottom. The image
            // scales to fit available height so the mascot dominates
            // the screen the way the Figma mock does.
            //
            // When QuestionRenderer is drawing the hero edge-to-edge
            // as a full-bleed background, it passes nil heroImageUrl
            // and we skip the inline image entirely.
            VStack(spacing: 0) {
                Spacer(minLength: 0)
                if let hero = heroImageUrl, !hero.isEmpty {
                    heroImage
                        .frame(maxWidth: .infinity)
                        .frame(maxHeight: .infinity)
                        .opacity(revealed ? 1 : 0)
                        .scaleEffect(revealed ? 1.0 : 0.92)
                        .animation(OnboardingMotion.entrySpring, value: revealed)
                    Spacer(minLength: 0)
                }
                OnboardingCTAButton(single.label) {
                    state.selectedValue = single.value
                    submit()
                }
            }
            .task {
                try? await Task.sleep(nanoseconds: 50_000_000)
                revealed = true
            }
        } else {
            VStack(spacing: 12) {
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 12) {
                        ForEach(Array(input.options.enumerated()), id: \.element.value) { idx, opt in
                            let isRevealed = revealed && idx < 24
                            card(opt)
                                .opacity(isRevealed ? 1 : 0)
                                .offset(y: (isRevealed ? 0 : 18)
                                        + OnboardingElastic.offsetY(
                                            index: idx,
                                            total: input.options.count,
                                            overscrollTop: overscrollTop,
                                            overscrollBottom: overscrollBottom))
                                .animation(
                                    OnboardingMotion.entrySpring
                                        .delay(OnboardingMotion.stagger(for: idx)),
                                    value: revealed
                                )
                        }
                    }
                    // Inner horizontal padding so the 1.04× selection
                    // scale on a tapped card doesn't clip against the
                    // ScrollView edges.
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                }
                .scrollBounceBehavior(.always)
                .onOnboardingScroll(top: $overscrollTop, bottom: $overscrollBottom)
                OnboardingCTAButton(ctaText, isEnabled: state.selectedValue != nil) {
                    submit()
                }
            }
            .task {
                try? await Task.sleep(nanoseconds: 50_000_000)
                revealed = true
            }
        }
    }

    /// Resolves `heroImageUrl` to either a bundled `Image(name)` or
    /// an `AsyncImage(url:)` fetch. Falls back to the bundled
    /// "Mascot" asset when the spec doesn't provide a value so older
    /// configs keep rendering the way they used to.
    @ViewBuilder
    private var heroImage: some View {
        let raw = heroImageUrl ?? "Mascot"
        if raw.lowercased().hasPrefix("http"), let url = URL(string: raw) {
            AsyncImage(url: url) { phase in
                switch phase {
                case .success(let img):
                    img.resizable().scaledToFit()
                default:
                    Color.clear
                }
            }
        } else {
            Image(raw)
                .resizable()
                .scaledToFit()
        }
    }

    @ViewBuilder
    private func card(_ opt: CardOption) -> some View {
        let isSelected = state.selectedValue == opt.value
        VStack(alignment: .center, spacing: opt.rows.isEmpty ? 0 : 8) {
            Text(opt.label)
                .font(AppTheme.Font.display(20, .semibold))
                .foregroundStyle(OnboardingPalette.titleDark)
            if !opt.rows.isEmpty {
                HStack(spacing: 18) {
                    ForEach(Array(opt.rows.enumerated()), id: \.offset) { _, r in
                        HStack(spacing: 4) {
                            Text(r.left)
                                .font(AppTheme.Font.body(11, .bold))
                                .foregroundStyle(scoreLabelColor(for: r.left))
                            Text(r.right)
                                .font(AppTheme.Font.body(13, .medium))
                                .foregroundStyle(OnboardingPalette.bodyMuted)
                        }
                    }
                }
            }
        }
        .padding(.vertical, opt.rows.isEmpty ? 18 : 14)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.white.opacity(0.6))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(isSelected
                                ? OnboardingPalette.accentBlue
                                : Color.white, lineWidth: 1)
                        .animation(OnboardingMotion.selectionPulse, value: isSelected)
                )
                .shadow(color: Color.black.opacity(0.04), radius: 8, x: 0, y: 2)
        )
        .scaleEffect(isSelected ? pulseScale : 1.0)
        .contentShape(Rectangle())
        .onTapGesture { select(opt.value) }
    }

    /// Brand colour per score system, matching the Figma q16 design:
    /// IELTS is red, TOEIC and TOEFL share the same brand blue.
    private func scoreLabelColor(for system: String) -> Color {
        switch system.uppercased() {
        case "IELTS": return Color(hex: 0xE63946)
        case "TOEIC": return Color(hex: 0x3EA5EF)
        case "TOEFL": return Color(hex: 0x3EA5EF)
        default:      return Color(hex: 0x3EA5EF)
        }
    }

    func select(_ value: String) {
        state.selectedValue = value
        withAnimation(OnboardingMotion.selectionPulse) { pulseScale = 1.04 }
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 140_000_000)
            withAnimation(OnboardingMotion.entrySpring) { pulseScale = 1.0 }
        }
    }

    func submit() {
        guard let v = state.selectedValue else { return }
        onCommit(.single(v))
    }

    @Observable
    final class CardsState {
        var selectedValue: String?
    }
}
