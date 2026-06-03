// EnglishTutor/Onboarding/Renderers/StoryRenderer.swift
import SwiftUI

/// OB01..OB06 "narrative" screens — Figma uses a full-bleed photo / 3D mascot
/// hero with a bold title near the bottom and a Continue pill below it. The
/// top chrome has the same segmented progress bar as the question screens but
/// represents the story chain (1/6, 2/6, …).
///
/// v1 ships without bespoke artwork — we fall back to a tinted gradient hero
/// + an SF Symbol so the engine and analytics layers can be exercised. When
/// real images land they'll come in via `spec.image_url`.
struct StoryRenderer: View {
    let spec: StorySpec
    let progressPosition: Int?
    let progressTotal: Int?
    let onAdvance: () -> Void
    let onBack: (() -> Void)?

    /// Stagger entry — hero fades + scales in first, title and
    /// subtitle slide up after a short delay (80ms apart). Total
    /// window ~280ms which is well under the 400ms cap.
    @State private var revealed: Bool = false

    init(spec: StorySpec,
         progressPosition: Int? = nil,
         progressTotal: Int? = nil,
         onAdvance: @escaping () -> Void,
         onBack: (() -> Void)? = nil) {
        self.spec = spec
        self.progressPosition = progressPosition
        self.progressTotal = progressTotal
        self.onAdvance = onAdvance
        self.onBack = onBack
    }

    /// True when `spec.imageUrl` points at something we can render —
    /// either a bundled asset name OR an http(s) URL we can fetch via
    /// AsyncImage. Drives the choice between the photo+gradient
    /// layout and the procedural fallback.
    private var hasRemoteHero: Bool {
        let raw = spec.imageUrl.lowercased()
        return raw.hasPrefix("http") && URL(string: spec.imageUrl) != nil
    }

    private var hasBundledHero: Bool {
        !spec.imageUrl.isEmpty && UIImage(named: spec.imageUrl) != nil
    }

    /// Resolves the hero image to either a bundled `Image` or an
    /// `AsyncImage(url:)` fetch.
    @ViewBuilder
    private var heroBackgroundImage: some View {
        if hasRemoteHero, let url = URL(string: spec.imageUrl) {
            AsyncImage(url: url) { phase in
                switch phase {
                case .success(let img):
                    img.resizable().aspectRatio(contentMode: .fill)
                default:
                    heroBackground
                }
            }
            .ignoresSafeArea()
        } else if let uiImage = UIImage(named: spec.imageUrl) {
            Image(uiImage: uiImage)
                .resizable()
                .aspectRatio(contentMode: .fill)
                .ignoresSafeArea()
        }
    }

    var body: some View {
        ZStack {
            if hasRemoteHero || hasBundledHero {
                // Bundled or remote hero artwork (clean photo, no overlay
                // copy). Render full-bleed as background; iOS draws the
                // title, subtitle, segmented progress, back chevron and
                // Continue pill on top.
                heroBackgroundImage
                    .opacity(revealed ? 1 : 0)
                    .animation(OnboardingMotion.entrySpring, value: revealed)
                // Bottom gradient so white title text reads cleanly over
                // any background photo. Top gradient softens the status
                // bar area.
                LinearGradient(
                    colors: [Color.black.opacity(0.0),
                             Color.black.opacity(0.0),
                             Color.black.opacity(0.35),
                             Color.black.opacity(0.55)],
                    startPoint: .top, endPoint: .bottom
                )
                .ignoresSafeArea()
                VStack(spacing: 0) {
                    topChrome
                        .padding(.horizontal, 20)
                        .padding(.top, 40)
                    Spacer(minLength: 0)
                    textBlock
                        .padding(.horizontal, 24)
                        .padding(.bottom, 24)
                    OnboardingCTAButton(spec.ctaText) { onAdvance() }
                        .padding(.horizontal, 24)
                        .padding(.bottom, 56)
                        .opacity(revealed ? 1 : 0)
                        .offset(y: revealed ? 0 : 16)
                        .animation(
                            OnboardingMotion.entrySpring
                                .delay(OnboardingMotion.stagger(for: 3)),
                            value: revealed
                        )
                }
            } else {
                // Procedural fallback if no bundled asset.
                heroBackground.ignoresSafeArea()
                VStack(spacing: 0) {
                    topChrome
                        .padding(.horizontal, 20)
                        .padding(.top, 40)
                    Spacer(minLength: 0)
                    heroArt
                        .frame(maxWidth: .infinity)
                        .frame(maxHeight: .infinity)
                        .scaleEffect(revealed ? 1.0 : 0.94)
                        .opacity(revealed ? 1 : 0)
                        .animation(OnboardingMotion.entrySpring, value: revealed)
                    textBlock
                        .padding(.horizontal, 24)
                        .padding(.bottom, 24)
                    OnboardingCTAButton(spec.ctaText) { onAdvance() }
                        .padding(.horizontal, 24)
                        .padding(.bottom, 56)
                        .opacity(revealed ? 1 : 0)
                        .offset(y: revealed ? 0 : 16)
                        .animation(
                            OnboardingMotion.entrySpring
                                .delay(OnboardingMotion.stagger(for: 3)),
                            value: revealed
                        )
                }
            }
        }
        .task {
            // One-runloop delay so the pre-animation state paints once
            // before we flip `revealed`. Same trick as ReportView L142.
            try? await Task.sleep(nanoseconds: 50_000_000)
            revealed = true
        }
    }

    /// Top bar: back chevron (if applicable) + segmented progress bar showing
    /// which story screen we're on (1/6, 2/6, …). We hide the bar entirely
    /// on screens that haven't been given a position (defensive — should never
    /// fire in production once the engine wires it).
    @ViewBuilder
    private var topChrome: some View {
        HStack(spacing: 12) {
            Button(action: { onBack?() }) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 28, height: 28)
                    .contentShape(Rectangle())
            }
            .opacity(onBack == nil ? 0 : 1)
            .disabled(onBack == nil)

            if let pos = progressPosition, let total = progressTotal, total > 0 {
                HStack(spacing: 4) {
                    ForEach(0..<total, id: \.self) { idx in
                        Capsule()
                            .fill(idx < pos
                                  ? Color(hex: "3EA5EF")
                                  : Color(hex: "A3B3BE"))
                            .frame(height: 6)
                    }
                }
            } else {
                Spacer()
            }

            // Visual balance for the chevron column on the left.
            Color.clear.frame(width: 28, height: 28)
        }
    }

    /// Full-bleed gradient placeholder. The real Figma file uses bespoke
    /// photography behind each OB screen — we'll wire `spec.image_url`
    /// up when assets land. The gradient is keyed off the title's hash so
    /// successive screens look distinct without us having to ship art.
    private var heroBackground: some View {
        let seed = abs(spec.title.hashValue)
        let palettes: [[Color]] = [
            [Color(hex: 0x1E5BC6), Color(hex: 0x66B0F5)],
            [Color(hex: 0x0A2E5C), Color(hex: 0x3477C2)],
            [Color(hex: 0x1B3F7A), Color(hex: 0x5AA0E0)],
            [Color(hex: 0x10355F), Color(hex: 0x4D8CCB)],
            [Color(hex: 0x2A6BB9), Color(hex: 0x9BC8EE)],
            [Color(hex: 0x153D7A), Color(hex: 0x5E9BD8)]
        ]
        let palette = palettes[seed % palettes.count]
        return LinearGradient(colors: palette,
                              startPoint: .topLeading,
                              endPoint: .bottomTrailing)
    }

    /// Decorative SF Symbol used as a hero placeholder until real artwork
    /// is wired through `spec.image_url`. It's intentionally generic — the
    /// purpose here is to validate layout, spacing, and the surrounding
    /// chrome rather than to ship a final visual.
    private var heroArt: some View {
        VStack(spacing: 14) {
            Image(systemName: "bubble.left.and.bubble.right.fill")
                .font(.system(size: 120, weight: .light))
                .foregroundStyle(Color.white.opacity(0.85))
            Image(systemName: "graduationcap.fill")
                .font(.system(size: 48, weight: .regular))
                .foregroundStyle(Color.white.opacity(0.6))
        }
    }

    /// Test hook — drives the `onAdvance` callback without needing to
    /// host the view in a simulator.
    func advance() { onAdvance() }
    /// Test hook — drives the `onBack` callback.
    func back()    { onBack?() }

    private var textBlock: some View {
        // Per Figma node 1600:10788 / 1600:10789:
        //   • Title: Bricolage Grotesque Bold, 24px, line-height 30,
        //     tracking -0.4, color white.
        //   • Subtitle: Bricolage Grotesque Medium, 18px, line-height
        //     24, color #c9c9c9.
        // User asked for "bigger" — bumped title to 26 and subtitle to
        // 18, kept tracking + line-height per Figma. Fonts bound
        // explicitly via `Font.custom` against the Bricolage faces
        // declared in Info.plist UIAppFonts (project.yml ll. 70-73).
        VStack(spacing: 14) {
            Text(spec.title)
                .font(.custom("BricolageGrotesque-Bold", size: 26))
                .fontWeight(.bold)
                .tracking(-0.4)
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .lineSpacing(4)
                .opacity(revealed ? 1 : 0)
                .offset(y: revealed ? 0 : 120)
                .animation(
                    OnboardingMotion.entrySpring
                        .delay(OnboardingMotion.stagger(for: 1)),
                    value: revealed
                )
            Text(spec.subtitle)
                .font(.custom("BricolageGrotesque-Medium", size: 18))
                .foregroundStyle(Color(red: 0.788, green: 0.788, blue: 0.788)) // #C9C9C9
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .lineSpacing(4)
                .opacity(revealed ? 1 : 0)
                .offset(y: revealed ? 0 : 100)
                .animation(
                    OnboardingMotion.entrySpring
                        .delay(OnboardingMotion.stagger(for: 3)),
                    value: revealed
                )
        }
        .padding(.horizontal, 24)
    }
}
