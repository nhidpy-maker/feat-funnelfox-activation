// EnglishTutor/Onboarding/Renderers/Question/TextInputRenderer.swift
import SwiftUI
import Observation

/// Text-entry question — Figma q01 ("What is your name?") and q10 ("What is
/// your goal?"). Centered placeholder rendered in a large display font, no
/// border / no card chrome (just the text on the canvas). A grey hint sits
/// below the field on screens that ship one (q10). The Continue pill is
/// pinned to the bottom of the available space and is disabled until the
/// trimmed input is non-empty.
struct TextInputRenderer: View {
    let input: TextInput
    let fieldKey: String
    let onCommit: (AnswerValue) -> Void
    let ctaText: String
    private let draftStore: OnboardingDraftStore
    @State private var state = TextState()
    @FocusState private var fieldFocused: Bool
    /// Entry fade for the field + hint — keeps the renderer feeling
    /// alive on first appear instead of just hard-cutting in.
    @State private var revealed: Bool = false
    /// Index into `cyclingHints`. Advances every ~4s while the screen
    /// is on, even when the user is mid-typing — they explicitly asked
    /// for the rotation to keep going regardless of focus.
    @State private var hintIndex: Int = 0

    init(input: TextInput,
         fieldKey: String,
         onCommit: @escaping (AnswerValue) -> Void,
         ctaText: String = "Continue",
         draftStore: OnboardingDraftStore = OnboardingDraftStore(),
         initialAnswer: AnswerValue? = nil) {
        self.input = input
        self.fieldKey = fieldKey
        self.onCommit = onCommit
        self.ctaText = ctaText
        self.draftStore = draftStore
        // Seed text from a previously committed answer so navigating back
        // restores the user's prior input. The `.onAppear` draft-fallback
        // only fires when this seed leaves the text empty.
        let seeded = TextState()
        if case .text(let t) = initialAnswer {
            seeded.text = String(t.prefix(input.maxLength))
        }
        _state = State(initialValue: seeded)
    }

    var text: String {
        get { state.text }
        nonmutating set { state.text = String(newValue.prefix(input.maxLength)) }
    }

    var body: some View {
        VStack(alignment: .center, spacing: 16) {
            Spacer().frame(height: 16)
            // axis: .vertical so the field wraps + grows as the user
            // types longer goals — q10 has a 240-char limit and the
            // example hints ("I want to negotiate a higher salary at
            // work.") already push past one line on a 393pt screen.
            // lineLimit caps growth so the layout doesn't shove the
            // Continue pill off-screen on very long inputs.
            TextField(
                "",
                text: Binding(
                    get: { state.text },
                    set: { state.text = String($0.prefix(input.maxLength)) }
                ),
                prompt: Text(input.placeholder).foregroundStyle(OnboardingPalette.placeholder),
                axis: .vertical
            )
            // Cap the field at 2 visible lines and shrink the font
            // when the user types past what fits at the base size,
            // so a long goal doesn't push the title up off-screen or
            // the Continue pill below the keyboard. Breakpoints are
            // empirical for a 337pt content width on iPhone 16 Pro
            // at AppTheme.Font.display (medium).
            .lineLimit(1...2)
            .fixedSize(horizontal: false, vertical: true)
            .font(AppTheme.Font.display(dynamicFontSize, .medium))
            .animation(.easeInOut(duration: 0.18), value: dynamicFontSize)
            .multilineTextAlignment(.center)
            .keyboardType(keyboardType)
            .submitLabel(.done)
            .onSubmit { submit() }
            .focused($fieldFocused)
            .padding(.horizontal, 8)
            .opacity(revealed ? 1 : 0)
            .offset(y: revealed ? 0 : 14)
            .animation(OnboardingMotion.entrySpring, value: revealed)
            // Keyboard toolbar Done button — guarantees the user can
            // commit even when the on-screen Continue pill is occluded
            // by the keyboard or its autocorrect popover. Bound to the
            // SAME submit path as the Continue button, so the two
            // affordances stay in sync.
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { submit() }
                        .foregroundStyle(OnboardingPalette.accentBlue)
                        .fontWeight(.semibold)
                        .disabled(trimmed.isEmpty)
                }
            }

            if !cyclingHints.isEmpty {
                // Slide-up + crossfade cycler. ZStack keeps both the
                // outgoing and incoming hint mounted during the
                // transition; .id(hintIndex) forces a fresh subview on
                // every advance so the asymmetric move/opacity
                // transition fires. Outgoing: slides UP and fades out.
                // Incoming: slides UP from below and fades in.
                ZStack {
                    Text(cyclingHints[hintIndex % cyclingHints.count])
                        .font(AppTheme.Font.body(14))
                        .foregroundStyle(OnboardingPalette.bodyMuted)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24)
                        .id(hintIndex)
                        .transition(.asymmetric(
                            insertion: .move(edge: .bottom).combined(with: .opacity),
                            removal:   .move(edge: .top)   .combined(with: .opacity)
                        ))
                }
                .frame(maxWidth: .infinity)
                .clipped()
                .opacity(revealed ? 1 : 0)
                .offset(y: revealed ? 0 : 14)
                .animation(
                    OnboardingMotion.entrySpring
                        .delay(OnboardingMotion.stagger(for: 1)),
                    value: revealed
                )
            }

            Spacer(minLength: 12)

            OnboardingCTAButton(ctaText, isEnabled: trimmed.isEmpty == false) {
                fieldFocused = false
                submit()
            }
        }
        .task {
            try? await Task.sleep(nanoseconds: 50_000_000)
            revealed = true
        }
        .task(id: cyclingHints.count) {
            // Only cycle when there's more than one hint to rotate.
            guard cyclingHints.count > 1 else { return }
            while !Task.isCancelled {
                // 4-second dwell between transitions. The transition
                // itself runs in ~350ms via the .easeInOut(0.35) below,
                // so the perceived rhythm is "read the hint, blink,
                // here's the next one."
                try? await Task.sleep(nanoseconds: 4_000_000_000)
                await MainActor.run {
                    withAnimation(.easeInOut(duration: 0.35)) {
                        hintIndex = (hintIndex + 1) % cyclingHints.count
                    }
                }
            }
        }
        .onAppear {
            // Seed any saved draft from a prior session so the user
            // doesn't lose mid-typing text across cold launches.
            if state.text.isEmpty, let draft = draftStore.load(for: fieldKey) {
                state.text = String(draft.prefix(input.maxLength))
            }
            // Auto-focus so the keyboard rides up immediately. Mirrors
            // the Figma reference (q01 ships with the keyboard visible).
            Task {
                try? await Task.sleep(nanoseconds: 200_000_000)
                await MainActor.run { fieldFocused = true }
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.willResignActiveNotification)) { _ in
            draftStore.save(state.text, for: fieldKey)
        }
    }

    @Observable
    final class TextState { var text: String = "" }

    /// Hints to cycle through under the field. Uses the schema's
    /// `hint_options` array when present (q10 ships ~8 example goals);
    /// falls back to the legacy single `hint` string so older configs
    /// keep rendering the way they used to.
    private var cyclingHints: [String] {
        if let opts = input.hintOptions, !opts.isEmpty { return opts }
        if let h = input.hint, !h.isEmpty { return [h] }
        return []
    }

    private var trimmed: String {
        state.text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Auto-shrink the field's font as the user types past what fits
    /// in two rows at the base 26pt. The breakpoints assume the
    /// ~337pt content width on iPhone 16 Pro and roughly preserve
    /// the rule "always 1–2 visible rows."
    private var dynamicFontSize: CGFloat {
        let len = trimmed.count
        switch len {
        case ..<50:   return 26
        case ..<90:   return 22
        case ..<140:  return 18
        case ..<200:  return 15
        default:      return 13
        }
    }

    private var keyboardType: UIKeyboardType {
        switch input.keyboard {
        case .default: return .default
        case .email:   return .emailAddress
        case .number:  return .numberPad
        }
    }

    func submit() {
        let value = trimmed
        guard !value.isEmpty else { return }
        onCommit(.text(String(value.prefix(input.maxLength))))
    }
}
