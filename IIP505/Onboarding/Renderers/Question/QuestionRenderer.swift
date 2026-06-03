// EnglishTutor/Onboarding/Renderers/Question/QuestionRenderer.swift
import SwiftUI

/// Top-level chrome for every onboarding question screen — top bar with
/// back chevron + continuous progress bar (filled proportionally to
/// `questionPosition / questionTotal` across the whole onboarding) +
/// overall "{position}/{total}" indicator on the right. Title block sits
/// centered under the chrome; the input view (text/list/cards/grid)
/// fills the rest.
struct QuestionRenderer: View {
    let spec: QuestionSpec
    let questionPosition: Int   // 1-based index across all enabled questions
    let questionTotal: Int      // total enabled questions in the flow
    let flowId: String
    let profile: OnboardingUserProfile
    let analytics: OnboardingAnalytics
    let onAdvance: () -> Void
    let onBack: (() -> Void)?

    /// Title + subtitle stagger entry. Reveals 50ms after first paint
    /// so the entrance is visible; question content (the input view)
    /// owns its own stagger.
    @State private var revealed: Bool = false

    init(spec: QuestionSpec,
         questionPosition: Int,
         questionTotal: Int,
         flowId: String,
         profile: OnboardingUserProfile,
         analytics: OnboardingAnalytics,
         onAdvance: @escaping () -> Void,
         onBack: (() -> Void)? = nil) {
        self.spec = spec
        self.questionPosition = questionPosition
        self.questionTotal = questionTotal
        self.flowId = flowId
        self.profile = profile
        self.analytics = analytics
        self.onAdvance = onAdvance
        self.onBack = onBack
    }

    var body: some View {
        ZStack {
            OnboardingBackground()
                .ignoresSafeArea()
            if let asset = fullBleedHeroAsset {
                Image(asset)
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .clipped()
                    .ignoresSafeArea()
                // Soft top scrim so the chrome (progress bar, back
                // chevron, section counter) sits on the same neutral
                // backdrop as every other question screen. Without
                // this the bar appears optically uneven against the
                // hero's blue gradient.
                LinearGradient(
                    colors: [
                        OnboardingPalette.canvasBase.opacity(0.95),
                        OnboardingPalette.canvasBase.opacity(0.0)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: 160)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .ignoresSafeArea(edges: .top)
                .allowsHitTesting(false)
            }
            VStack(alignment: .leading, spacing: 18) {
                topBar
                titleBlock
                    .padding(.top, 8)
                inputView
                    .padding(.top, 6)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 20)
        }
        .task {
            // One-frame delay so the offset/opacity-0 state renders
            // for a tick before springing in.
            try? await Task.sleep(nanoseconds: 50_000_000)
            revealed = true
        }
    }

    /// Info-screen questions (single ack option) with a bundled hero asset
    /// render the hero edge-to-edge behind the chrome instead of as a
    /// contained image. The inner SingleSelectCardsRenderer skips its
    /// inline hero in that case so we don't double-render.
    private var fullBleedHeroAsset: String? {
        guard let hero = spec.heroImageUrl,
              !hero.isEmpty,
              !hero.lowercased().hasPrefix("http") else { return nil }
        if case .singleSelectCards(let i) = spec.input,
           i.options.count == 1,
           i.options.first?.rows.isEmpty == true {
            return hero
        }
        return nil
    }

    /// Figma top chrome: back chevron + continuous progress bar + overall
    /// "{position}/{total}" text. The bar fills proportionally to
    /// `questionPosition / questionTotal` across the whole onboarding;
    /// the current question counts as in-progress and contributes to the
    /// fill so screen 1 already shows visible progress.
    private var topBar: some View {
        HStack(spacing: 12) {
            Button(action: { onBack?() }) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(Color.titleDarkColor)
                    .frame(width: 28, height: 28)
                    .contentShape(Rectangle())
            }
            .opacity(onBack == nil ? 0 : 1)
            .disabled(onBack == nil)

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(OnboardingPalette.progressTrack)
                    Capsule()
                        .fill(OnboardingPalette.accentBlue)
                        .frame(width: geo.size.width * progressFraction)
                }
            }
            .frame(height: 6)
            // Spring the fill width so progress sweeps in like the chart
            // draw-in on Report rather than slamming.
            .animation(OnboardingMotion.entrySpring, value: progressFraction)

            Text("\(questionPosition)/\(questionTotal)")
                .font(AppTheme.Font.body(15))
                .foregroundStyle(Color(hex: 0x5E5E5E))
                .fixedSize()
        }
    }

    private var progressFraction: CGFloat {
        guard questionTotal > 0 else { return 0 }
        return min(max(CGFloat(questionPosition) / CGFloat(questionTotal), 0), 1)
    }

    private var titleBlock: some View {
        VStack(alignment: .center, spacing: 8) {
            Text(spec.title)
                .font(AppTheme.Font.display(26, .bold))
                .foregroundStyle(.black)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, alignment: .center)
                .fixedSize(horizontal: false, vertical: true)
                .lineSpacing(2)
                .opacity(revealed ? 1 : 0)
                .offset(y: revealed ? 0 : 18)
                .animation(OnboardingMotion.entrySpring, value: revealed)
            if let sub = spec.subtitle, !sub.isEmpty {
                Text(sub)
                    .font(AppTheme.Font.body(15))
                    .foregroundStyle(Color(hex: 0x5E5E5E))
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .opacity(revealed ? 1 : 0)
                    .offset(y: revealed ? 0 : 18)
                    .animation(
                        OnboardingMotion.entrySpring
                            .delay(OnboardingMotion.stagger(for: 1)),
                        value: revealed
                    )
            }
        }
    }

    @ViewBuilder
    private var inputView: some View {
        // Look up any prior answer so child renderers can seed their
        // selection state — keeps the user's pick visible when they
        // navigate back to a previously answered question.
        let prior = profile.answer(for: spec.fieldKey)
        switch spec.input {
        case .text(let i):
            TextInputRenderer(input: i,
                              fieldKey: spec.fieldKey,
                              onCommit: commit,
                              ctaText: spec.ctaText,
                              initialAnswer: prior)
        case .singleSelectList(let i):
            SingleSelectListRenderer(input: i,
                                     onCommit: commit,
                                     initialAnswer: prior)
        case .singleSelectCards(let i):
            SingleSelectCardsRenderer(input: i,
                                      onCommit: commit,
                                      ctaText: spec.ctaText,
                                      heroImageUrl: fullBleedHeroAsset == nil ? spec.heroImageUrl : nil,
                                      initialAnswer: prior)
        case .gridTiles(let i):
            let filtered = gridInputAfterDependencies(original: i)
            // If a previously-saved target_level is now below the new
            // current_level (e.g. user went back and bumped current_level
            // up), the option no longer exists in `filtered.options`, so
            // we drop the seed and force a re-pick.
            let seed = isOptionStillAvailable(prior: prior, in: filtered.options) ? prior : nil
            GridTilesRenderer(input: filtered,
                              onCommit: commit,
                              initialAnswer: seed)
        }
    }

    func commit(_ value: AnswerValue) {
        profile.set(value, for: spec.fieldKey)
        // Cascade: when current_level moves above the stored target_level,
        // drop the now-invalid target_level so it doesn't get submitted as
        // a contradiction and the user is forced to re-pick from the
        // filtered set on the target_level screen.
        if spec.fieldKey == "current_level",
           case .single(let newCurrent) = value,
           case .single(let savedTarget)? = profile.answer(for: "target_level"),
           let curRank = Self.cefrRank(newCurrent),
           let tgtRank = Self.cefrRank(savedTarget),
           tgtRank < curRank {
            profile.remove(for: "target_level")
        }
        analytics.questionAnswered(flowId: flowId, fieldKey: spec.fieldKey,
                                   answerKind: value.analyticsKind)
        onAdvance()
    }

    /// For the `target_level` question: hide every CEFR option ranked
    /// strictly below the user's saved `current_level`. Equal rank stays
    /// (a user at B1 may target B1). For any other field, returns the
    /// input unchanged.
    private func gridInputAfterDependencies(original: GridTilesInput) -> GridTilesInput {
        guard spec.fieldKey == "target_level",
              case .single(let currentRaw)? = profile.answer(for: "current_level"),
              let minRank = Self.cefrRank(currentRaw) else {
            return original
        }
        let filtered = original.options.filter { opt in
            // Unknown option values (shouldn't happen in the bundled
            // config) survive the filter so we don't accidentally hide
            // a future non-CEFR option that ships under target_level.
            guard let rank = Self.cefrRank(opt.value) else { return true }
            return rank >= minRank
        }
        return GridTilesInput(type: original.type,
                              columns: original.columns,
                              options: filtered,
                              maxSelections: original.maxSelections)
    }

    private func isOptionStillAvailable(prior: AnswerValue?, in options: [TileOption]) -> Bool {
        switch prior {
        case .single(let v): return options.contains { $0.value == v }
        case .multi, .text, .none: return true
        }
    }

    /// Index into `CEFRLevel.allCases` (a0 < a1 < a2 < b1 < b2 < c1 < c2)
    /// for a raw schema value like "a1". Returns nil for non-CEFR strings.
    private static func cefrRank(_ value: String) -> Int? {
        guard let level = CEFRLevel(loose: value) else { return nil }
        return CEFRLevel.allCases.firstIndex(of: level)
    }
}

// MARK: - Shared Figma palette + background

/// Per-screen tokens pulled from the Figma onboarding frames. Kept local to
/// the onboarding module so they don't leak into the rest of the app's
/// AppTheme (which targets the post-onboarding product surface).
enum OnboardingPalette {
    /// `#3EA5EF` — the active progress segment / primary CTA fill.
    static let accentBlue   = Color(hex: 0x3EA5EF)
    /// `#0088FF` — splash background + return-key blue.
    static let coreBlue     = Color(hex: 0x0088FF)
    /// `#CFD7EA` — empty segment background on the segmented progress bar.
    static let progressTrack = Color(hex: 0xCFD7EA)
    /// `#F1F5FD` — base onboarding canvas background.
    static let canvasBase   = Color(hex: 0xF1F5FD)
    /// `#252525` — bold value text in cards & summaries.
    static let titleDark    = Color(hex: 0x252525)
    /// `#5E5E5E` — sub-text + counter colour.
    static let bodyMuted    = Color(hex: 0x5E5E5E)
    /// `#939393` — placeholder text.
    static let placeholder  = Color(hex: 0x939393)
}

/// Figma `bg` element on every question screen: a soft tilted radial wash
/// from light-blue → near-white → light-blue across the canvas. We
/// approximate it with a linear gradient overlay on the base canvas; the
/// real Figma file uses a 1126×1410 image which we skip in v1.
struct OnboardingBackground: View {
    var body: some View {
        ZStack {
            OnboardingPalette.canvasBase
            LinearGradient(
                colors: [
                    Color(hex: 0xD9E4F7),
                    Color(hex: 0xF1F5FD),
                    Color(hex: 0xCDE0F5)
                ],
                startPoint: .topTrailing,
                endPoint: .bottomLeading
            )
            .opacity(0.5)
        }
    }
}

extension Color {
    fileprivate static var titleDarkColor: Color { Color(hex: 0x252525) }
}

// MARK: - Pill button (Figma "Continue" CTA)

/// Brand "Continue" pill used across every CTA in onboarding. Matches the
/// Figma button: 24pt radius, 56pt tall, deep inner glow + drop-shadow,
/// disabled state drops opacity and removes the shadow.
struct OnboardingCTAButton: View {
    let title: String
    let isEnabled: Bool
    let action: () -> Void

    init(_ title: String, isEnabled: Bool = true, action: @escaping () -> Void) {
        self.title = title
        self.isEnabled = isEnabled
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.custom("BricolageGrotesque-Bold", size: 18))
                .fontWeight(.bold)
                .tracking(-0.2)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 56)
                .background(
                    ZStack {
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .fill(OnboardingPalette.accentBlue)
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [
                                        Color.white.opacity(0.35),
                                        Color.clear,
                                        Color.white.opacity(0.25)
                                    ],
                                    startPoint: .top, endPoint: .bottom
                                )
                            )
                            .blendMode(.plusLighter)
                            .opacity(0.6)
                    }
                )
                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                .shadow(color: Color(hex: 0x33AAFF).opacity(0.3), radius: 8, x: 0, y: 8)
                .opacity(isEnabled ? 1 : 0.4)
        }
        // PressableScaleStyle gives a ~0.96 spring-loaded press scale
        // matching the tactile feel of CategoryCard and ContextCarousel.
        // Without this, the brand CTA reads as flat compared to the
        // rest of the app's buttons.
        .buttonStyle(PressableScaleStyle())
        .disabled(!isEnabled)
    }
}
