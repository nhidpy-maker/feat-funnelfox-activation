//
//  LearningPathAnimationDemo.swift
//
//  Self-contained extract of the LearningPath animations from
//  EnglishTutor's Home tab. Drop this single file into any iOS 17+
//  SwiftUI project — there are no external dependencies (no
//  AppTheme, no design-system helpers, no custom asset images, no
//  data stores). Demo data is hard-coded.
//
//  Animations on display:
//    1. Dashed-path draw-in   — `Path.trim` driven by `drawProgress`
//    2. Marching dashes       — `dashPhase` repeatForever
//    3. Avatar pop-in stagger — 60 ms-spaced spring increments
//    4. Active-node breathing — easeInOut.repeatForever pulse
//    5. Elastic "mochi stretch" on overscroll (cubic-decayed offset
//       per row, asymmetric top/bottom factors)
//    6. `scrollTransition` fade/scale near viewport edges
//
//  All types live inside `enum LearningPathAnimation` so this file
//  won't collide with same-named symbols in the host project.
//
//  Entry point:   `LearningPathAnimation.Demo()`
//
import SwiftUI

enum LearningPathAnimation {

    // MARK: - Data model

    enum LessonColor: String, CaseIterable {
        case green, yellow, red, blue, grey
    }

    struct PathLesson: Identifiable, Equatable {
        let id: String
        let title: String
        let category: String
        let subtitle: String
        let color: LessonColor
    }

    // MARK: - Demo container

    /// Drop this view anywhere to see the full animation set in
    /// context. Wires up a `ScrollView` with PreferenceKey-based
    /// overscroll tracking so the elastic stretch works out of the
    /// box without depending on iOS 18 scroll APIs.
    struct Demo: View {
        @State private var overscrollTop: CGFloat = 0
        @State private var overscrollBottom: CGFloat = 0
        @State private var contentH: CGFloat = 0
        @State private var viewportH: CGFloat = 0

        var body: some View {
            ScrollView {
                LearningPath(
                    lessons: Self.demoLessons,
                    overscrollTop: overscrollTop,
                    overscrollBottom: overscrollBottom
                )
                .padding(.horizontal, 20)
                .padding(.vertical, 16)
                .background(
                    GeometryReader { proxy in
                        Color.clear.preference(
                            key: ContentHeightKey.self,
                            value: proxy.size.height
                        )
                    }
                )
                .background(
                    GeometryReader { proxy in
                        Color.clear.preference(
                            key: OffsetKey.self,
                            value: proxy.frame(in: .named("path-scroll")).minY
                        )
                    }
                )
            }
            .scrollBounceBehavior(.always)
            .coordinateSpace(.named("path-scroll"))
            .background(
                GeometryReader { proxy in
                    Color.clear.preference(
                        key: ViewportHeightKey.self,
                        value: proxy.size.height
                    )
                }
            )
            .onPreferenceChange(OffsetKey.self) { y in
                overscrollTop = max(0, y)
                if contentH > 0 && viewportH > 0 {
                    overscrollBottom = max(0, -y - (contentH - viewportH))
                }
            }
            .onPreferenceChange(ContentHeightKey.self) { contentH = $0 }
            .onPreferenceChange(ViewportHeightKey.self) { viewportH = $0 }
            .background(
                LinearGradient(
                    colors: [Color.white, Color.gray],
                    startPoint: .top, endPoint: .bottom
                )
                    .ignoresSafeArea()
            )
        }

        // 16-item demo deck: 10 cycled history + 4 recent + 2 locked.
        // The blue (active) lesson sits at index 13.
        static let demoLessons: [PathLesson] = {
            let copy: [(String, String, String)] = [
                ("Order coffee",         "ORDERING",     "Café"),
                ("Small talk at work",   "SOCIAL",       "Office"),
                ("Pitch your idea",      "PRESENT",      "Meeting"),
                ("Negotiate a price",    "BARGAINING",   "Market"),
                ("Phone interview prep", "INTERVIEW",    "Recruiter"),
                ("Tech standup update",  "REPORTING",    "Daily sync"),
                ("Ask for help",         "ASSISTANCE",   "Support"),
                ("Give directions",      "WAYFINDING",   "Street"),
                ("Make a reservation",   "PLANNING",     "Restaurant"),
                ("Describe a problem",   "TROUBLESHOOT", "Tech support"),
                ("Introduce yourself",   "INTRODUCE",    "Networking"),
                ("Decline politely",     "BOUNDARIES",   "Email"),
                ("Disagree calmly",      "DEBATE",       "Team chat"),
                ("Mock interview",       "INTERVIEW",    "HR practice"),
                ("Future lesson",        "UPCOMING",     "Locked"),
                ("Future lesson",        "UPCOMING",     "Locked"),
            ]
            let history: [LessonColor] = (0..<10).map {
                [.green, .yellow, .red][$0 % 3]
            }
            let recent: [LessonColor] = [.green, .yellow, .red, .blue, .grey, .grey]
            let colors = history + recent
            return zip(colors, copy).enumerated().map { i, pair in
                let (color, c) = pair
                return PathLesson(
                    id: "lesson.\(i)",
                    title: c.0, category: c.1, subtitle: c.2,
                    color: color
                )
            }
        }()
    }

    // MARK: - Preference keys (for elastic-overscroll wiring)

    private struct OffsetKey: PreferenceKey {
        static let defaultValue: CGFloat = 0
        static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
            value = nextValue()
        }
    }
    private struct ContentHeightKey: PreferenceKey {
        static let defaultValue: CGFloat = 0
        static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
            value = nextValue()
        }
    }
    private struct ViewportHeightKey: PreferenceKey {
        static let defaultValue: CGFloat = 0
        static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
            value = nextValue()
        }
    }

    // MARK: - LearningPath — the actual animation view

    struct LearningPath: View {

        let lessons: [PathLesson]
        /// Positive when ScrollView is pulled past its top edge.
        var overscrollTop: CGFloat = 0
        /// Positive when pulled past the bottom edge.
        var overscrollBottom: CGFloat = 0

        // ---- Animation state ------------------------------------
        /// 0 → 1, animated on appear. Drives `Path.trim` so the
        /// dashed serpentine progressively "draws" itself in.
        @State private var drawProgress: Double = 0
        /// How many avatars have popped in so far (0 → N).
        @State private var revealedCount: Int = 0
        /// Breathing pulse applied ONLY to the blue active node.
        @State private var pulseScale: CGFloat = 1.0
        /// Animated to negative values so dashes appear to march
        /// along the path direction.
        @State private var dashPhase: CGFloat = 0

        // ---- Layout constants -----------------------------------
        static let topPadding: CGFloat = 16
        static let haloRadius: CGFloat = 70
        /// Row pitch = 2·haloRadius. With this invariant the bottom
        /// of halo i and the top of halo i+1 share a horizontal
        /// line, so the bridge collapses to a clean horizontal
        /// segment with no kink.
        static var rowSpacing: CGFloat { haloRadius * 2 }
        private let edgeInset: CGFloat = 36
        private let avatarSize: CGFloat = 64
        private let activeAvatarSize: CGFloat = 70

        private enum Side { case left, right }
        private func sideForIndex(_ i: Int) -> Side {
            i % 2 == 0 ? .left : .right
        }

        // Even index = LEFT column, odd = RIGHT. Always positions
        // using `avatarSize` (not `activeAvatarSize`) so the active
        // node still aligns on the shared vertical grid — bridges
        // stay horizontal even though the active avatar is bigger.
        private func centre(for i: Int, in size: CGSize) -> CGPoint {
            let half = avatarSize / 2
            let side = sideForIndex(i)
            let x: CGFloat = side == .left
                ? edgeInset + half
                : size.width - edgeInset - half
            let y = Self.topPadding + half + CGFloat(i) * Self.rowSpacing
            return CGPoint(x: x, y: y)
        }

        private var contentHeight: CGFloat {
            guard !lessons.isEmpty else { return 0 }
            let lastY = Self.topPadding + avatarSize / 2
                + CGFloat(lessons.count - 1) * Self.rowSpacing
            return lastY + avatarSize / 2 + 8
        }

        var body: some View {
            GeometryReader { geo in
                ZStack(alignment: .topLeading) {
                    // Each lesson owns its halo + the outgoing
                    // bridge to the next lesson. Together they
                    // chain into a continuous serpentine, with
                    // each segment .trim()-ed to its share of
                    // `drawProgress` so the whole path draws in
                    // sequence on first appear.
                    ForEach(Array(lessons.enumerated()), id: \.element.id) { i, lesson in
                        haloPath(for: i, in: geo.size)
                            .trim(from: 0, to: trim(forHaloIndex: i))
                            .stroke(
                                pathColour(for: lesson.color).opacity(0.85),
                                style: StrokeStyle(
                                    lineWidth: 3, lineCap: .round,
                                    dash: [7, 6], dashPhase: dashPhase
                                )
                            )
                        if i < lessons.count - 1 {
                            bridgePath(from: i, to: i + 1, in: geo.size)
                                .trim(from: 0, to: trim(forBridgeIndex: i))
                                .stroke(
                                    pathColour(for: lesson.color).opacity(0.85),
                                    style: StrokeStyle(
                                        lineWidth: 3, lineCap: .round,
                                        dash: [7, 6], dashPhase: dashPhase
                                    )
                                )
                        }
                    }
                    // Avatars + labels sit on top of the path.
                    // Each fades up when `revealedCount` crosses
                    // its index. The active node also breathes.
                    // `elasticOffsetY` adds the per-row mochi
                    // stretch during overscroll.
                    ForEach(Array(lessons.enumerated()), id: \.element.id) { i, lesson in
                        let c = centre(for: i, in: geo.size)
                        let isActive = lesson.color == .blue
                        let s: CGFloat = isActive ? activeAvatarSize : avatarSize
                        let isRevealed = i < revealedCount
                        let stretchY = elasticOffsetY(for: i)
                        avatar(for: lesson)
                            .scaleEffect((isRevealed ? 1.0 : 0.3) * (isActive ? pulseScale : 1.0))
                            .opacity(isRevealed ? 1 : 0)
                            .offset(y: isRevealed ? 0 : 20)
                            .scrollTransitionBounce(
                                maxScale: isActive ? 1.10 : 1.05,
                                minScale: 0.88
                            )
                            .position(x: c.x, y: c.y + stretchY)
                        textStack(for: lesson, align: sideForIndex(i) == .left ? .leading : .trailing)
                            .frame(width: 175, alignment: sideForIndex(i) == .left ? .leading : .trailing)
                            .opacity(isRevealed ? 1 : 0)
                            .offset(x: isRevealed ? 0 : (sideForIndex(i) == .left ? -12 : 12),
                                    y: isRevealed ? 0 : 8)
                            .scrollTransitionBounce(maxScale: 1.0, minScale: 0.85)
                            .position(
                                x: sideForIndex(i) == .left
                                    ? c.x + s / 2 + 24 + 88
                                    : c.x - s / 2 - 24 - 88,
                                y: c.y + stretchY
                            )
                    }
                }
            }
            .frame(height: contentHeight)
            .task(id: lessons.map(\.id)) { await runEntryAnimation() }
        }

        // MARK: - Elastic overscroll

        /// Per-row Y offset = cubic decay × anchor strength ×
        /// overscroll amount. Pulls the row AWAY from the edge
        /// being stretched: top overscroll pushes top rows DOWN
        /// (away from sticky chrome above), bottom overscroll
        /// pushes bottom rows UP (away from the home indicator).
        ///
        /// Factors are asymmetric because iOS rubber-band yields
        /// much more travel at the top (~200 pt) than at the
        /// bottom (~10–20 pt) — so the bottom factor needs more
        /// gain to read on screen.
        private func elasticOffsetY(for i: Int) -> CGFloat {
            let n = max(1, lessons.count - 1)
            let anchorStrength: CGFloat = 0.7
            let topAnchor    = pow(CGFloat(n - i) / CGFloat(n), 3)
            let bottomAnchor = pow(CGFloat(i)     / CGFloat(n), 3)
            let topShift    = -overscrollTop    * topAnchor    * anchorStrength
            let bottomShift =  overscrollBottom * bottomAnchor * anchorStrength
            return topShift + bottomShift
        }

        // MARK: - Animation choreography

        /// `drawProgress` is split across haloes + bridges,
        /// interleaved. Halo i → slot 2i; bridge i → slot 2i+1.
        /// Total slots = 2N − 1.
        private func trim(forHaloIndex i: Int) -> CGFloat {
            let total = max(1, 2 * lessons.count - 1)
            let segStart = Double(2 * i) / Double(total)
            let segEnd   = Double(2 * i + 1) / Double(total)
            return CGFloat(((drawProgress - segStart) / (segEnd - segStart))
                               .clamped(to: 0...1))
        }
        private func trim(forBridgeIndex i: Int) -> CGFloat {
            let total = max(1, 2 * lessons.count - 1)
            let segStart = Double(2 * i + 1) / Double(total)
            let segEnd   = Double(2 * i + 2) / Double(total)
            return CGFloat(((drawProgress - segStart) / (segEnd - segStart))
                               .clamped(to: 0...1))
        }

        /// Entry choreography — total ~1.3 s:
        ///   t=0       reset all animated state
        ///   t=0       path begins drawing (0.7 s ease-out)
        ///   t=0       dashes begin marching (1 s loop, forever)
        ///   t=0..~1s  avatars pop in every 60 ms (spring)
        ///   t=~1.1s   active node starts breathing (forever)
        @MainActor
        private func runEntryAnimation() async {
            drawProgress = 0
            revealedCount = 0
            pulseScale = 1.0
            dashPhase = 0

            withAnimation(.easeOut(duration: 0.7)) { drawProgress = 1 }
            withAnimation(.linear(duration: 1.0).repeatForever(autoreverses: false)) {
                dashPhase = -13
            }
            for i in 0..<lessons.count {
                try? await Task.sleep(nanoseconds: 60_000_000)
                let isActive = lessons[i].color == .blue
                let spring: Animation = isActive
                    ? .spring(response: 0.5,  dampingFraction: 0.42)
                    : .spring(response: 0.35, dampingFraction: 0.55)
                withAnimation(spring) { revealedCount = i + 1 }
            }
            try? await Task.sleep(nanoseconds: 100_000_000)
            withAnimation(.easeInOut(duration: 1.1).repeatForever(autoreverses: true)) {
                pulseScale = 1.14
            }
        }

        // MARK: - Path geometry

        /// Half-circle "halo" wrapping the outer side of avatar i.
        /// Drawn as a 40-step polyline (not `addArc`) so `trim`
        /// has linear-parameterised resolution.
        private func haloPath(for i: Int, in size: CGSize) -> Path {
            let base = centre(for: i, in: size)
            // Centre INCLUDING elastic stretch so the halo follows
            // its avatar on screen during overscroll.
            let c = CGPoint(x: base.x, y: base.y + elasticOffsetY(for: i))
            let side = sideForIndex(i)
            let R = Self.haloRadius
            return Path { p in
                let steps = 40
                let direction: Double = side == .left ? -1 : 1
                for s in 0...steps {
                    let t = Double(s) / Double(steps)
                    let angle = -Double.pi / 2 + direction * .pi * t
                    let pt = CGPoint(
                        x: c.x + R * cos(angle),
                        y: c.y + R * sin(angle)
                    )
                    if s == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
                }
            }
        }

        /// Bridge between two halos. Straight line from src halo
        /// bottom (cx, cy+R) to dst halo top (cx, cy-R). Horizontal
        /// at rest because `rowSpacing == 2R`; tilts during
        /// overscroll because the elastic offsets differ per row.
        private func bridgePath(from srcIdx: Int, to dstIdx: Int, in size: CGSize) -> Path {
            let R = Self.haloRadius
            let srcBase = centre(for: srcIdx, in: size)
            let dstBase = centre(for: dstIdx, in: size)
            let srcY = srcBase.y + elasticOffsetY(for: srcIdx)
            let dstY = dstBase.y + elasticOffsetY(for: dstIdx)
            return Path { p in
                p.move(to: CGPoint(x: srcBase.x, y: srcY + R))
                p.addLine(to: CGPoint(x: dstBase.x, y: dstY - R))
            }
        }

        // MARK: - Avatar render recipe

        /// 3D-ball recipe shared by Good/Okay/Bad/Current variants:
        /// coloured halo glow → solid disc → top-left highlight →
        /// bottom-right rim → white border → centre icon → tinted
        /// drop shadow. Locked is the special case: nearly-white
        /// disc with NO glow / NO highlight / NO border / NO shadow
        /// — the "muted" read comes from the lock icon being drawn
        /// in light blue on top of the near-white surface.
        private func avatar(for lesson: PathLesson) -> some View {
            let isActive = lesson.color == .blue
            let isLocked = lesson.color == .grey
            let size: CGFloat = isActive ? activeAvatarSize : avatarSize
            let bg = colour(for: lesson.color)
            return ZStack {
                if !isLocked {
                    Circle()
                        .fill(bg.opacity(isActive ? 0.28 : 0.22))
                        .frame(width: size + (isActive ? 32 : 18),
                               height: size + (isActive ? 32 : 18))
                        .blur(radius: isActive ? 12 : 8)
                }
                Circle().fill(bg)
                if !isLocked {
                    Circle()
                        .fill(RadialGradient(
                            colors: [
                                .white.opacity(isActive ? 0.60 : 0.28),
                                .white.opacity(0.0)
                            ],
                            center: UnitPoint(x: 0.28, y: 0.22),
                            startRadius: 0,
                            endRadius: size * 0.55
                        ))
                    Circle()
                        .fill(RadialGradient(
                            colors: isActive
                                ? [.white.opacity(0.0), .white.opacity(0.35)]
                                : [.black.opacity(0.0), .black.opacity(0.14)],
                            center: UnitPoint(x: 0.78, y: 0.85),
                            startRadius: size * 0.25,
                            endRadius: size * (isActive ? 0.65 : 0.55)
                        ))
                    Circle().strokeBorder(.white.opacity(0.80), lineWidth: 3)
                }
                iconView(for: lesson, isActive: isActive, isLocked: isLocked)
            }
            .frame(width: size, height: size)
            .shadow(
                color: shadowColour(for: lesson.color),
                radius: 16, x: 0, y: 6
            )
        }

        /// Drop-shadow tint: avatar fill at 60 % opacity for loud
        /// states. Locked has no cast shadow.
        private func shadowColour(for color: LessonColor) -> Color {
            color == .grey ? .clear : colour(for: color).opacity(0.60)
        }

        /// Icon at the disc centre. SF Symbols throughout (the
        /// original used a custom 3D star asset; substituted here
        /// with `star.fill` to keep the extract dependency-free).
        @ViewBuilder
        private func iconView(for lesson: PathLesson,
                              isActive: Bool, isLocked: Bool) -> some View {
            let img = Image(systemName: icon(for: lesson.color))
                .font(.system(size: 30, weight: .bold))
            if isLocked {
                img.foregroundStyle(LinearGradient(
                    colors: [Color.white, Color.white.opacity(0.5)],
                    startPoint: .top, endPoint: .bottom
                ))
            } else {
                img.foregroundStyle(.white)
                    .shadow(color: .black.opacity(isActive ? 0.15 : 0.08),
                            radius: 1, y: 1)
            }
        }

        private func icon(for color: LessonColor) -> String {
            switch color {
            case .blue:                   return "mic.fill"
            case .grey:                   return "lock.fill"
            case .green, .yellow, .red:   return "star.fill"
            }
        }

        // MARK: - Text labels

        private func textStack(for lesson: PathLesson,
                               align: HorizontalAlignment) -> some View {
            VStack(alignment: align, spacing: 6) {
                Text(lesson.title)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(titleColour(for: lesson.color))
                    .lineLimit(2)
                VStack(alignment: align, spacing: 2) {
                    Text(lesson.category.uppercased())
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Color.black)
                        .tracking(0.2)
                    Text(lesson.subtitle)
                        .font(.system(size: 11))
                        .foregroundStyle(Color.gray)
                }
            }
            .multilineTextAlignment(align == .leading ? .leading : .trailing)
        }

        // MARK: - Colours

        /// Avatar disc fill, per state.
        private func colour(for color: LessonColor) -> Color {
            switch color {
            case .green:  return Color(red: 0.10,  green: 0.70,  blue: 0.42)
            case .yellow: return Color(red: 0.937, green: 0.667, blue: 0.157)
            case .red:    return Color(red: 0.886, green: 0.275, blue: 0.275)
            case .blue:   return Color.blue
            case .grey:   return Color(red: 0.984, green: 0.99,  blue: 0.996)
            }
        }

        /// Title text — slightly darker than the avatar fill so it
        /// reads on light backgrounds.
        private func titleColour(for color: LessonColor) -> Color {
            switch color {
            case .green:  return Color.green
            case .yellow: return Color.yellow
            case .red:    return Color.yellow
            case .blue:   return Color.blue
            case .grey:   return Color.black
            }
        }

        /// Dashed-path stroke colour. Locked uses a separate
        /// blue-gray (#9DB2CE) — using its near-white disc colour
        /// would make the path invisible against the wallpaper.
        private func pathColour(for color: LessonColor) -> Color {
            color == .grey ? Color.gray : colour(for: color)
        }
    }
}

#Preview { LearningPathAnimation.Demo() }

// MARK: - File-scope helpers
// Extensions must live at file scope (Swift doesn't allow nesting
// extensions inside enums), but they stay file-private so they
// won't collide with anything in the host project.

private extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(
            .sRGB,
            red:   Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >>  8) & 0xFF) / 255,
            blue:  Double( hex        & 0xFF) / 255,
            opacity: opacity
        )
    }
}

private extension Comparable {
    func clamped(to range: ClosedRange<Self>) -> Self {
        min(max(self, range.lowerBound), range.upperBound)
    }
}

private extension View {
    /// iOS 17+ scroll-transition. Asymmetric dead-zone so rows
    /// fade over the TOP 15 % of travel and the BOTTOM 1 %; the
    /// middle 84 % stays at full size + opacity (so a row resting
    /// near the top of the visible region doesn't get faded just
    /// from sitting there).
    @ViewBuilder
    func scrollTransitionBounce(
        maxScale: CGFloat = 1.06,
        minScale: CGFloat = 0.78
    ) -> some View {
        if #available(iOS 17.0, *) {
            self.scrollTransition { content, phase in
                content
                    .scaleEffect(CGFloat(1.0 - (1.0 - minScale) *
                                             max(max(0, (-phase.value - 0.85) / 0.15),
                                                 max(0, (phase.value - 0.99) / 0.01))))
                    .opacity(1.0 - 0.55 *
                                 max(max(0, (-phase.value - 0.85) / 0.15),
                                     max(0, (phase.value - 0.99) / 0.01)))
            }
        } else {
            self
        }
    }
}
