import Foundation

/// 15-shape viseme set, modelled on Meta Oculus Lipsync (the de-facto game-
/// industry standard, used by Ready Player Me / VRChat / Unity avatars).
/// Coarse enough to be cheaply driven from a heuristic G2P, fine enough that
/// /i/, /u/, /a/, /m/ each look visibly different on the mascot.
enum Viseme: Hashable {
    case silence       // sil — closed/neutral
    case bilabial      // PP — p, b, m (lips closed)
    case labiodental   // FF — f, v (lower lip → upper teeth)
    case dental        // TH — th (tongue between teeth, slight jaw)
    case alveolar      // DD — t, d, n (tongue → ridge, small jaw)
    case velar         // kk — k, g, ng (back of tongue, mid jaw)
    case postalveolar  // CH — sh, ch, j (rounded lips, slight jaw)
    case sibilant      // SS — s, z (lips slightly spread, teeth nearly closed)
    case lateral       // nn — l (tongue tip up, mouth open-ish)
    case approximant   // RR — r, w, y (rounded mid)
    case openVowel     // aa — /ɑ æ ʌ/ (jaw wide open, neutral lips)
    case midVowel      // E  — /ɛ eɪ/ (jaw mid, lips spread)
    case frontVowel    // I  — /i ɪ/ (jaw small, lips spread wide)
    case roundedMid    // O  — /oʊ ɔ/ (jaw mid, lips round)
    case roundedHigh   // U  — /u ʊ/ (jaw small, lips fully rounded)
}

/// ARKit blendshape weights for one viseme. Field names match the standard
/// 52-shape ARKit set (`mouthSmileLeft/Right` collapsed into `mouthSmile`
/// since we always drive them symmetrically). Values come from blending
/// Ready-Player-Me's published Oculus→ARKit table with the Audio2Face/Azure
/// frame data for natural-speech anchors. They're tuned for the *peak* of
/// each viseme; transitions between visemes are interpolated by `VisemeSpring`'s
/// per-blendshape critically-damped springs (see `VisemeSpring.swift`).
struct VisemeWeights: Equatable {
    var jawOpen:         Float = 0
    var mouthClose:      Float = 0
    var mouthSmile:      Float = 0   // applied to both Left and Right
    var mouthFunnel:     Float = 0
    var mouthPucker:     Float = 0
    var mouthShrugUpper: Float = 0
    var mouthLowerDown:  Float = 0   // applied to both Left and Right
    var mouthUpperUp:    Float = 0   // applied to both Left and Right
    var mouthStretch:    Float = 0   // applied to both Left and Right
    var mouthDimple:     Float = 0   // applied to both Left and Right
    var mouthPress:      Float = 0   // applied to both Left and Right
    var mouthRollLower:  Float = 0
    var mouthRollUpper:  Float = 0

    static let silence = VisemeWeights(mouthClose: 0.25)

    /// All blendshapes at zero — used as the initial state of springs and as
    /// the additive identity for `+`.
    static let zero = VisemeWeights()

    /// Linear interpolation between two recipes — used for the inter-viseme
    /// crossfade so the mouth doesn't snap between shapes (which reads
    /// robotic).
    static func lerp(_ a: VisemeWeights, _ b: VisemeWeights, _ t: Float) -> VisemeWeights {
        let t = max(0, min(1, t))
        var out = VisemeWeights()
        out.jawOpen         = a.jawOpen         + (b.jawOpen         - a.jawOpen)         * t
        out.mouthClose      = a.mouthClose      + (b.mouthClose      - a.mouthClose)      * t
        out.mouthSmile      = a.mouthSmile      + (b.mouthSmile      - a.mouthSmile)      * t
        out.mouthFunnel     = a.mouthFunnel     + (b.mouthFunnel     - a.mouthFunnel)     * t
        out.mouthPucker     = a.mouthPucker     + (b.mouthPucker     - a.mouthPucker)     * t
        out.mouthShrugUpper = a.mouthShrugUpper + (b.mouthShrugUpper - a.mouthShrugUpper) * t
        out.mouthLowerDown  = a.mouthLowerDown  + (b.mouthLowerDown  - a.mouthLowerDown)  * t
        out.mouthUpperUp    = a.mouthUpperUp    + (b.mouthUpperUp    - a.mouthUpperUp)    * t
        out.mouthStretch    = a.mouthStretch    + (b.mouthStretch    - a.mouthStretch)    * t
        out.mouthDimple     = a.mouthDimple     + (b.mouthDimple     - a.mouthDimple)     * t
        out.mouthPress      = a.mouthPress      + (b.mouthPress      - a.mouthPress)      * t
        out.mouthRollLower  = a.mouthRollLower  + (b.mouthRollLower  - a.mouthRollLower)  * t
        out.mouthRollUpper  = a.mouthRollUpper  + (b.mouthRollUpper  - a.mouthRollUpper)  * t
        return out
    }

    /// Per-blendshape sum, clamped to [0,1]. Used to combine a viseme's base
    /// recipe with its anticipatory `coartBlend` lip-shape contribution.
    static func + (a: VisemeWeights, b: VisemeWeights) -> VisemeWeights {
        func clip(_ x: Float) -> Float { min(1, max(0, x)) }
        var out = VisemeWeights()
        out.jawOpen         = clip(a.jawOpen         + b.jawOpen)
        out.mouthClose      = clip(a.mouthClose      + b.mouthClose)
        out.mouthSmile      = clip(a.mouthSmile      + b.mouthSmile)
        out.mouthFunnel     = clip(a.mouthFunnel     + b.mouthFunnel)
        out.mouthPucker     = clip(a.mouthPucker     + b.mouthPucker)
        out.mouthShrugUpper = clip(a.mouthShrugUpper + b.mouthShrugUpper)
        out.mouthLowerDown  = clip(a.mouthLowerDown  + b.mouthLowerDown)
        out.mouthUpperUp    = clip(a.mouthUpperUp    + b.mouthUpperUp)
        out.mouthStretch    = clip(a.mouthStretch    + b.mouthStretch)
        out.mouthDimple     = clip(a.mouthDimple     + b.mouthDimple)
        out.mouthPress      = clip(a.mouthPress      + b.mouthPress)
        out.mouthRollLower  = clip(a.mouthRollLower  + b.mouthRollLower)
        out.mouthRollUpper  = clip(a.mouthRollUpper  + b.mouthRollUpper)
        return out
    }

    /// Filter to lip-shape blendshapes only — the components that "leak"
    /// across phoneme boundaries via anticipatory coarticulation. Jaw, dimple,
    /// shrug, lower/upper-down etc. are NOT lip-shape — they're vertical or
    /// pressure components that stay tied to the articulating phoneme.
    var lipShape: VisemeWeights {
        VisemeWeights(
            mouthSmile: mouthSmile,
            mouthFunnel: mouthFunnel,
            mouthPucker: mouthPucker,
            mouthStretch: mouthStretch
        )
    }

    /// Scale every component by `s`. Used for `lipShape × coartStrength`.
    static func * (a: VisemeWeights, s: Float) -> VisemeWeights {
        var out = VisemeWeights()
        out.jawOpen         = a.jawOpen         * s
        out.mouthClose      = a.mouthClose      * s
        out.mouthSmile      = a.mouthSmile      * s
        out.mouthFunnel     = a.mouthFunnel     * s
        out.mouthPucker     = a.mouthPucker     * s
        out.mouthShrugUpper = a.mouthShrugUpper * s
        out.mouthLowerDown  = a.mouthLowerDown  * s
        out.mouthUpperUp    = a.mouthUpperUp    * s
        out.mouthStretch    = a.mouthStretch    * s
        out.mouthDimple     = a.mouthDimple     * s
        out.mouthPress      = a.mouthPress      * s
        out.mouthRollLower  = a.mouthRollLower  * s
        out.mouthRollUpper  = a.mouthRollUpper  * s
        return out
    }
}

/// One step in a word's viseme track. Fractions across all entries in a word
/// sum to 1.0 over the word's audio interval. `coartBlend` is added on top of
/// `viseme.weights` at frame time to give the consonant some of the lip shape
/// of the upcoming vowel (anticipatory coarticulation).
struct TimedViseme: Equatable {
    let viseme: Viseme
    let durationFraction: Float
    let coartBlend: VisemeWeights
}

extension Viseme {
    /// Typical articulation duration relative to a vowel. Used by the
    /// VoiceManager driver to weight how much of a word's audio interval
    /// each viseme gets, instead of dividing equally — equal slices made
    /// the /m/ in "me" hold half the word, leaving the audible /i/ vowel
    /// silent on screen.
    var durationWeight: Float {
        switch self {
        case .openVowel, .midVowel, .frontVowel, .roundedMid, .roundedHigh:
            return 1.0     // vowels: ~150 ms typical
        case .bilabial, .labiodental:
            return 0.35    // closures: ~50-80 ms
        case .dental, .alveolar, .velar:
            return 0.30    // brief stops/fricatives
        case .postalveolar, .sibilant:
            return 0.45    // /sh/ /ch/ slightly longer
        case .lateral, .approximant:
            return 0.50
        case .silence:
            return 0.40
        }
    }

    /// Peak blendshape recipe for this viseme.
    var weights: VisemeWeights {
        switch self {
        case .silence:
            return VisemeWeights(mouthClose: 0.15)
        case .bilabial:
            // /m b p/ — lips meet, jaw shut.
            return VisemeWeights(
                jawOpen: 0.0,
                mouthClose: 0.60,
                mouthPress: 0.25,
                mouthRollLower: 0.10,
                mouthRollUpper: 0.10)
        case .labiodental:
            // /f v/ — lower lip tucks under upper teeth.
            return VisemeWeights(
                jawOpen: 0.05,
                mouthFunnel: 0.10,
                mouthLowerDown: 0.35,
                mouthRollLower: 0.25)
        case .dental:
            // /θ ð/ — tongue between teeth, jaw slightly open.
            return VisemeWeights(
                jawOpen: 0.18,
                mouthSmile: 0.10,
                mouthLowerDown: 0.20)
        case .alveolar:
            // /t d n/ — tongue → alveolar ridge, mouth slightly open.
            return VisemeWeights(
                jawOpen: 0.15,
                mouthShrugUpper: 0.20,
                mouthDimple: 0.10)
        case .velar:
            // /k g ŋ/ — back tongue, jaw moderately open.
            return VisemeWeights(
                jawOpen: 0.30,
                mouthShrugUpper: 0.25)
        case .postalveolar:
            // /ʃ tʃ dʒ ʒ/ — lips slightly rounded + protruded.
            return VisemeWeights(
                jawOpen: 0.18,
                mouthFunnel: 0.45,
                mouthPucker: 0.30)
        case .sibilant:
            // /s z/ — teeth nearly together, lips slightly spread.
            return VisemeWeights(
                jawOpen: 0.06,
                mouthSmile: 0.20,
                mouthShrugUpper: 0.20,
                mouthDimple: 0.25)
        case .lateral:
            // /l/ — tongue tip up, jaw open-ish.
            return VisemeWeights(
                jawOpen: 0.18,
                mouthSmile: 0.10,
                mouthShrugUpper: 0.25)
        case .approximant:
            // /r w j/ — rounded mid shape.
            return VisemeWeights(
                jawOpen: 0.20,
                mouthFunnel: 0.30,
                mouthPucker: 0.25)
        case .openVowel:
            // /ɑ æ ʌ/ — jaw clearly open.
            return VisemeWeights(
                jawOpen: 0.55,
                mouthLowerDown: 0.20,
                mouthStretch: 0.05)
        case .midVowel:
            // /ɛ eɪ ə/ — jaw mid, lips relaxed-spread.
            return VisemeWeights(
                jawOpen: 0.30,
                mouthSmile: 0.18,
                mouthDimple: 0.08)
        case .frontVowel:
            // /i ɪ/ — small jaw, lips spread.
            return VisemeWeights(
                jawOpen: 0.12,
                mouthSmile: 0.45,
                mouthStretch: 0.25,
                mouthDimple: 0.18)
        case .roundedMid:
            // /oʊ ɔ/ — mid jaw, lips rounded.
            return VisemeWeights(
                jawOpen: 0.28,
                mouthFunnel: 0.45,
                mouthPucker: 0.25)
        case .roundedHigh:
            // /u ʊ/ — small jaw, lips puckered.
            return VisemeWeights(
                jawOpen: 0.10,
                mouthFunnel: 0.55,
                mouthPucker: 0.50)
        }
    }
}

// MARK: - CMU dict / ARPABET → Viseme mapping

/// Maps CMU Pronouncing Dictionary phoneme tokens (ARPABET, e.g. `AA1`,
/// `M`, `IH0`) to our 15-viseme set. CMU uses 39 phonemes total — vowels
/// carry a stress digit (0 = unstressed, 1 = primary, 2 = secondary).
/// See https://en.wikipedia.org/wiki/ARPABET.
enum ARPABETPhonemes {
    /// Pick the visually-dominant viseme of a word from its CMU phoneme list
    /// (e.g. `["HH", "AH0", "L", "OW1"]` for "hello"). Strategy:
    ///   1. Primary-stressed vowel (`1`)
    ///   2. Secondary-stressed vowel (`2`)
    ///   3. Unstressed vowel — but `AH0` is the schwa /ə/ in CMU, which is
    ///      mid-mouth neutral, NOT the open /ʌ/ that stressed `AH1` denotes.
    ///      Same for unstressed `IH0` ≈ schwa-i. Mapping these to `.midVowel`
    ///      is what makes function words like "the", "a", "of" stop looking
    ///      like jaw-drops.
    ///   4. First consonant — for words with no vowel ("shh", "tsk")
    static func dominantViseme(forPhonemes tokens: [String]) -> Viseme {
        // Pass 1+2: primary then secondary stress
        for stress in ["1", "2"] {
            for tok in tokens where tok.hasSuffix(stress) {
                if let v = viseme(forPhoneme: tok) { return v }
            }
        }
        // Pass 3: unstressed vowels — schwa correction
        for tok in tokens {
            if tok == "AH0" || tok == "IH0" || tok == "ER0" { return .midVowel }
            let bare = String(tok.filter { !$0.isNumber })
            if let v = vowelMap[bare] { return v }
        }
        // Pass 4: first consonant
        for tok in tokens {
            if let v = consonantMap[tok] { return v }
        }
        return .silence
    }

    /// Single-phoneme viseme lookup. Handles stress digits and the schwa
    /// rule for `AH0`/`IH0`/`ER0` (unstressed reductions look mid-mouth, not
    /// open). Returns `nil` only for empty/unknown phoneme tokens.
    static func viseme(forPhoneme phoneme: String) -> Viseme? {
        if phoneme == "AH0" || phoneme == "IH0" || phoneme == "ER0" { return .midVowel }
        let bare = String(phoneme.filter { !$0.isNumber })
        if let v = vowelMap[bare] { return v }
        if let v = consonantMap[phoneme] { return v }
        if let v = consonantMap[bare] { return v }
        return nil
    }

    /// Convert a CMU phoneme list into a timed viseme track for one word.
    /// Keeps every visible phoneme (drops only silent `HH` and word-internal
    /// flapped T/D), collapses consonant clusters, splits diphthongs, and adds
    /// anticipatory lip-shape coarticulation on consonants preceding vowels.
    ///
    /// See `docs/superpowers/specs/2026-05-06-mouth-motion-design.md` for
    /// the design rationale and trace examples.
    static func coarticulatedVisemes(forPhonemes phonemes: [String]) -> [TimedViseme] {
        guard !phonemes.isEmpty else {
            return [TimedViseme(viseme: .silence, durationFraction: 1.0, coartBlend: .zero)]
        }
        let filtered = applyFlapRule(phonemes)
        var tokens: [VisemeToken] = []
        for p in filtered {
            tokens.append(contentsOf: expandPhonemeTokens(p))
        }
        tokens = collapseClusters(tokens)
        if tokens.isEmpty {
            return [TimedViseme(viseme: .silence, durationFraction: 1.0, coartBlend: .zero)]
        }
        let withCoart = applyCoart(tokens)
        // Use the *original* phoneme count for word-duration estimate — pre-
        // collapse, pre-flap-drop. It's a rough estimate either way; the
        // original count tracks audio length more reliably than the post-
        // collapse token count.
        let wordSec = Double(phonemes.count) * LipSyncTuning.estimatedSecPerPhoneme
        let clamped = applyMinVisibleClamp(withCoart, wordSec: wordSec)
        let total = clamped.map { $0.0.weight }.reduce(0, +)
        guard total > 0 else {
            return [TimedViseme(viseme: .silence, durationFraction: 1.0, coartBlend: .zero)]
        }
        return clamped.map { (tok, blend) in
            TimedViseme(viseme: tok.viseme, durationFraction: tok.weight / total, coartBlend: blend)
        }
    }

    /// For each consonant entry whose next entry is a vowel, set coart blend =
    /// (next vowel's lipShape) × coartStrength. Vowels and final consonants
    /// get .zero. This is the *anticipatory* (rightward) coart only.
    private static func applyCoart(_ tokens: [VisemeToken]) -> [(VisemeToken, VisemeWeights)] {
        var out: [(VisemeToken, VisemeWeights)] = []
        for (i, tok) in tokens.enumerated() {
            if consonantVisemes.contains(tok.viseme),
               i + 1 < tokens.count,
               !consonantVisemes.contains(tokens[i + 1].viseme),
               tokens[i + 1].viseme != .silence {
                let blend = tokens[i + 1].viseme.weights.lipShape * LipSyncTuning.coartStrength
                out.append((tok, blend))
            } else {
                out.append((tok, .zero))
            }
        }
        return out
    }

    /// Merge any entry whose actual duration would fall below `minVisemeSec`
    /// into its visually-closer neighbor. Distance = L2 over the recipe
    /// blendshape vectors. The merged entry inherits the neighbor's viseme
    /// and coart, gaining only the merged-in entry's weight.
    private static func applyMinVisibleClamp(
        _ entries: [(VisemeToken, VisemeWeights)],
        wordSec: Double
    ) -> [(VisemeToken, VisemeWeights)] {
        guard entries.count > 1 else { return entries }
        // If the estimated word duration already gives every entry exactly
        // minVisemeSec or less, there's no room to clamp — return as-is.
        // This prevents diphthong sub-entries from being incorrectly merged
        // when a single phoneme expands to 2 tokens with a tiny wordSec.
        guard wordSec > Double(entries.count) * LipSyncTuning.minVisemeSec else {
            return entries
        }
        let totalWeight = entries.map { $0.0.weight }.reduce(0, +)
        guard totalWeight > 0 else { return entries }
        let minWeight = Float(LipSyncTuning.minVisemeSec / wordSec) * totalWeight
        var current = entries
        // Single pass — merge any flickery entry into closer neighbor. Repeat
        // until no entry is below threshold or only one entry remains.
        while current.count > 1 {
            guard let badIdx = current.firstIndex(where: { $0.0.weight < minWeight }) else {
                break
            }
            // Pick neighbor with smaller L2 distance to the bad entry's recipe
            let badRecipe = current[badIdx].0.viseme.weights
            let prevDist: Float = badIdx > 0
                ? l2Distance(badRecipe, current[badIdx - 1].0.viseme.weights)
                : .greatestFiniteMagnitude
            let nextDist: Float = badIdx < current.count - 1
                ? l2Distance(badRecipe, current[badIdx + 1].0.viseme.weights)
                : .greatestFiniteMagnitude
            let mergeIdx = prevDist <= nextDist ? badIdx - 1 : badIdx + 1
            // Merge: add bad's weight to neighbor's, drop bad. Neighbor keeps
            // its own viseme and coart blend.
            let mergedWeight = current[mergeIdx].0.weight + current[badIdx].0.weight
            current[mergeIdx] = (
                VisemeToken(viseme: current[mergeIdx].0.viseme, weight: mergedWeight),
                current[mergeIdx].1
            )
            current.remove(at: badIdx)
        }
        return current
    }

    private static func l2Distance(_ a: VisemeWeights, _ b: VisemeWeights) -> Float {
        func sq(_ x: Float, _ y: Float) -> Float { let d = x - y; return d * d }
        let s = sq(a.jawOpen, b.jawOpen)
              + sq(a.mouthClose, b.mouthClose)
              + sq(a.mouthSmile, b.mouthSmile)
              + sq(a.mouthFunnel, b.mouthFunnel)
              + sq(a.mouthPucker, b.mouthPucker)
              + sq(a.mouthShrugUpper, b.mouthShrugUpper)
              + sq(a.mouthLowerDown, b.mouthLowerDown)
              + sq(a.mouthUpperUp, b.mouthUpperUp)
              + sq(a.mouthStretch, b.mouthStretch)
              + sq(a.mouthDimple, b.mouthDimple)
              + sq(a.mouthPress, b.mouthPress)
              + sq(a.mouthRollLower, b.mouthRollLower)
              + sq(a.mouthRollUpper, b.mouthRollUpper)
        return s.squareRoot()
    }

    /// Set of viseme types that are "consonants" for clustering purposes.
    /// Diphthong sub-entries are vowels, so they break clusters as expected.
    private static let consonantVisemes: Set<Viseme> = [
        .bilabial, .labiodental, .dental, .alveolar, .velar,
        .postalveolar, .sibilant, .lateral, .approximant
    ]

    /// Cluster primary-viseme precedence. First match wins; falls back to
    /// the first consonant in the cluster if none of these appear.
    private static let clusterPrecedence: [Viseme] = [
        .bilabial, .labiodental, .sibilant, .postalveolar
    ]

    /// Collapse runs of 2 consecutive consonant tokens into one entry. The
    /// algorithm is greedy left-to-right: whenever two consecutive consonants
    /// appear, they are merged and the scan advances by 2 (so a 3-consonant
    /// run NGL produces one cluster entry for NG and then a lone L). The
    /// collapsed entry's viseme is chosen by scanning the pair left-to-right
    /// for the first consonant whose viseme appears in `clusterPrecedence`; if
    /// neither does, the first consonant's viseme is used. Its weight is
    /// `LipSyncTuning.clusterDurationWeight` (slightly longer than a single
    /// consonant since a cluster holds one visible shape across two phonemes).
    private static func collapseClusters(_ tokens: [VisemeToken]) -> [VisemeToken] {
        var out: [VisemeToken] = []
        let precedenceSet = Set(clusterPrecedence)
        var i = 0
        while i < tokens.count {
            if consonantVisemes.contains(tokens[i].viseme),
               i + 1 < tokens.count,
               consonantVisemes.contains(tokens[i + 1].viseme) {
                // Pair of consecutive consonants → collapse to one entry.
                // Scan left-to-right for the first that appears in precedenceSet.
                let pairVisemes = [tokens[i].viseme, tokens[i + 1].viseme]
                let primary = pairVisemes.first(where: { precedenceSet.contains($0) }) ?? pairVisemes[0]
                out.append(VisemeToken(viseme: primary, weight: LipSyncTuning.clusterDurationWeight))
                i += 2
            } else {
                out.append(tokens[i])
                i += 1
            }
        }
        return out
    }

    /// Diphthong splits — each emits two visemes with a weight ratio.
    /// Order is `(firstViseme, firstFraction, secondViseme, secondFraction)`.
    /// Fractions sum to 1.0 within the diphthong; in the final track they
    /// scale by the vowel's durationWeight (1.0).
    private static let diphthongSplit: [String: (Viseme, Float, Viseme, Float)] = [
        "AY": (.openVowel,  0.55, .frontVowel,  0.45),  // /aɪ/ "high"
        "AW": (.openVowel,  0.55, .roundedHigh, 0.45),  // /aʊ/ "how"
        "OW": (.roundedMid, 0.55, .roundedHigh, 0.45),  // /oʊ/ "go"
        "OY": (.roundedMid, 0.50, .frontVowel,  0.50),  // /ɔɪ/ "boy"
        "EY": (.midVowel,   0.55, .frontVowel,  0.45),  // /eɪ/ "face"
    ]

    /// Internal: each emitted token is either a single viseme (weight =
    /// `durationWeight`) or a diphthong sub-entry (weight = `durationWeight ×
    /// splitRatio`). Track sub-weights so fractions reflect the diphthong
    /// glide ratio in normalization.
    private struct VisemeToken {
        let viseme: Viseme
        let weight: Float       // scaled by diphthong split if applicable
    }

    /// Apply the American English "flap" rule: a `T` or `D` between two
    /// vowels word-internally is realized as a quick alveolar tap that's
    /// visually negligible (e.g. "butter" /bʌɾɚ/, "wedding" /wɛɾɪŋ/).
    /// Word-initial and word-final `T D` are preserved.
    private static func applyFlapRule(_ phonemes: [String]) -> [String] {
        guard phonemes.count >= 3 else { return phonemes }
        var out: [String] = []
        for (i, p) in phonemes.enumerated() {
            let bare = String(p.filter { !$0.isNumber })
            if (bare == "T" || bare == "D"),
               i > 0, i < phonemes.count - 1,
               isVowelPhoneme(phonemes[i - 1]),
               isVowelPhoneme(phonemes[i + 1]) {
                continue   // flap — drop
            }
            out.append(p)
        }
        return out
    }

    private static func isVowelPhoneme(_ phoneme: String) -> Bool {
        let bare = String(phoneme.filter { !$0.isNumber })
        return vowelMap[bare] != nil || diphthongSplit[bare] != nil
    }

    private static func expandPhonemeTokens(_ phoneme: String) -> [VisemeToken] {
        let bare = String(phoneme.filter { !$0.isNumber })
        // Drop silent breath aspiration — it's neither audible nor visible.
        if bare == "HH" { return [] }
        if let split = diphthongSplit[bare] {
            return [
                VisemeToken(viseme: split.0, weight: split.0.durationWeight * split.1),
                VisemeToken(viseme: split.2, weight: split.2.durationWeight * split.3),
            ]
        }
        if let v = viseme(forPhoneme: phoneme) {
            return [VisemeToken(viseme: v, weight: v.durationWeight)]
        }
        return []
    }

    private static let vowelMap: [String: Viseme] = [
        "AA": .openVowel,    // "father"  /ɑ/
        "AE": .openVowel,    // "cat"     /æ/
        "AH": .openVowel,    // "but"     /ʌ/ stressed; /ə/ unstressed (still mostly open visually)
        "AO": .roundedMid,   // "caught"  /ɔ/
        "AW": .openVowel,    // "how"     /aʊ/ — opens to back
        "AY": .openVowel,    // "high"    /aɪ/ — opens to front
        "EH": .midVowel,     // "bed"     /ɛ/
        "ER": .midVowel,     // "her"     /ɝ/
        "EY": .midVowel,     // "face"    /eɪ/
        "IH": .frontVowel,   // "bit"     /ɪ/
        "IY": .frontVowel,   // "see"     /i/
        "OW": .roundedMid,   // "go"      /oʊ/
        "OY": .roundedMid,   // "boy"     /ɔɪ/
        "UH": .roundedHigh,  // "book"    /ʊ/
        "UW": .roundedHigh,  // "food"    /u/
    ]

    private static let consonantMap: [String: Viseme] = [
        "B": .bilabial, "M": .bilabial, "P": .bilabial,
        "F": .labiodental, "V": .labiodental,
        "DH": .dental, "TH": .dental,
        "D": .alveolar, "N": .alveolar, "T": .alveolar,
        "G": .velar, "K": .velar, "NG": .velar,
        "CH": .postalveolar, "JH": .postalveolar,
        "SH": .postalveolar, "ZH": .postalveolar,
        "S": .sibilant, "Z": .sibilant,
        "L": .lateral,
        "R": .approximant, "W": .approximant, "Y": .approximant,
        "HH": .silence,
    ]
}

// MARK: - Misaki IPA → Viseme mapping (kept for reference, currently unused)

/// Maps Misaki/Kokoro G2P output to our 15-viseme set. Misaki uses a mostly-
/// IPA inventory plus uppercase shorthand for diphthongs (`A`=face, `I`=high,
/// `W`=how, `Y`=boy, `O`=go) — see https://github.com/hexgrad/misaki/blob/main/EN_PHONES.md.
enum MisakiPhonemes {
    /// Picks the visually-dominant viseme of a word from its Misaki IPA
    /// string. Strategy: find the *stressed* vowel (next vowel after `ˈ` or
    /// `ˌ` marker) — that's the longest-articulated, most visually salient
    /// shape. Falls back to the first vowel anywhere, then to the first
    /// consonant, then `.silence`.
    static func dominantViseme(forWordIPA ipa: String) -> Viseme {
        // Pass 1: stressed vowel
        var sawStress = false
        for ch in ipa {
            if ch == "ˈ" || ch == "ˌ" { sawStress = true; continue }
            if sawStress, let v = vowelMap[ch] { return v }
        }
        // Pass 2: first vowel (unstressed words like "the", "a")
        for ch in ipa {
            if let v = vowelMap[ch] { return v }
        }
        // Pass 3: first consonant (e.g. "shh" → sibilant)
        for ch in ipa {
            if let v = consonantMap[ch] { return v }
        }
        return .silence
    }

    private static let vowelMap: [Character: Viseme] = [
        // Pure vowels
        "i":  .frontVowel,    // "easy"
        "ɪ":  .frontVowel,    // "brick"
        "ᵻ":  .frontVowel,    // "boxes" (between schwa and ɪ)
        "ɛ":  .midVowel,      // "bed"
        "ə":  .midVowel,      // schwa
        "ᵊ":  .midVowel,      // muted schwa
        "ɜ":  .midVowel,      // "her"
        "ʌ":  .openVowel,     // "sun"
        "æ":  .openVowel,     // "ash"
        "ɑ":  .openVowel,     // "spa"
        "ɔ":  .roundedMid,    // "all"
        "u":  .roundedHigh,   // "flu"
        "ʊ":  .roundedHigh,   // "wood"
        // Misaki diphthongs (uppercase shorthand). Map to the *closing*
        // target shape — that's the more visually distinctive end of each.
        "A":  .midVowel,      // /eɪ/ "face"
        "I":  .openVowel,     // /aɪ/ "high"
        "W":  .openVowel,     // /aʊ/ "how"
        "Y":  .roundedMid,    // /ɔɪ/ "boy"
        "O":  .roundedMid,    // /oʊ/ "go"
    ]

    private static let consonantMap: [Character: Viseme] = [
        "p": .bilabial, "b": .bilabial, "m": .bilabial,
        "f": .labiodental, "v": .labiodental,
        "θ": .dental, "ð": .dental,
        "t": .alveolar, "d": .alveolar, "n": .alveolar, "ɾ": .alveolar,
        "k": .velar, "ɡ": .velar, "g": .velar, "ŋ": .velar,
        "ʃ": .postalveolar, "ʒ": .postalveolar,
        "ʧ": .postalveolar, "ʤ": .postalveolar,
        "s": .sibilant, "z": .sibilant,
        "l": .lateral,
        "ɹ": .approximant, "w": .approximant, "j": .approximant,
        "h": .silence,   // visually neutral
    ]
}

// MARK: - Word-level viseme tokenizer

/// Emits **one dominant viseme per word** (plus brief silence between words),
/// rather than one per phoneme. Cartoon-style lip-sync — the mouth holds a
/// single shape for the duration of each word and only changes between words.
/// Per-phoneme tracking flaps the jaw too fast to read on a small mascot face;
/// per-word reads as deliberate speech.
///
/// The dominant viseme of a word is its first vowel (digraph or single),
/// since English stress patterns and the longest-articulated vowel usually
/// coincide with the first stressed syllable. Wrong for ~25% of multi-syllable
/// words ("computer" gets `o` instead of `u`), but for short tutor prompts
/// the visual mismatch is rarely noticeable.
///
/// Each word's viseme is repeated `word.count` times in the output sequence,
/// while a silence between words counts as just one entry. With the driver's
/// uniform-time distribution that means a 5-letter word holds its shape ~5×
/// longer than the inter-word silence — proportional to actual speech timing.
enum Phonemizer {
    static func phonemize(_ text: String) -> [Viseme] {
        var out: [Viseme] = []
        let lowered = text.lowercased()
        var word = ""

        func flushWord() {
            guard !word.isEmpty else { return }
            let v = dominantViseme(in: word)
            // Hold the word's shape proportionally to its length. min 2 so
            // single-letter words ("I", "a") still get visible airtime.
            let holdCount = max(2, word.count)
            for _ in 0..<holdCount { out.append(v) }
            word = ""
        }

        for ch in lowered {
            if ch.isLetter {
                word.append(ch)
            } else {
                flushWord()
                if !out.isEmpty, out.last != .silence {
                    out.append(.silence)
                }
            }
        }
        flushWord()
        return out
    }

    static func dominantViseme(in word: String) -> Viseme {
        let chars = Array(word)
        for i in 0..<chars.count {
            // Vowel digraphs first — "see" should match "ee" not "e".
            if i + 1 < chars.count {
                let pair = String(chars[i]) + String(chars[i + 1])
                if let v = vowelDigraphMap[pair] { return v }
            }
            if let v = singleVowelMap(chars[i], position: i) { return v }
        }
        // No vowel found (e.g. "shh", "tsk") → pick the dominant consonant
        // viseme of the first letter so the word still has a shape.
        if let first = chars.first, let v = consonantFallback[first] { return v }
        return .silence
    }

    private static let vowelDigraphMap: [String: Viseme] = [
        "ee": .frontVowel,
        "ea": .frontVowel,
        "ie": .frontVowel,
        "ei": .midVowel,
        "ey": .midVowel,
        "ai": .midVowel,
        "ay": .midVowel,
        "oo": .roundedHigh,
        "ou": .roundedMid,
        "ow": .roundedMid,
        "oa": .roundedMid,
        "oe": .roundedMid,
        "au": .openVowel,
        "aw": .openVowel,
    ]

    private static func singleVowelMap(_ c: Character, position i: Int) -> Viseme? {
        switch c {
        case "a": return .openVowel
        case "e": return .midVowel
        case "i": return .frontVowel
        case "o": return .roundedMid
        case "u": return .roundedHigh
        case "y" where i > 0: return .frontVowel   // 'y' is consonantal at word-start
        default: return nil
        }
    }

    private static let consonantFallback: [Character: Viseme] = [
        "p": .bilabial, "b": .bilabial, "m": .bilabial,
        "f": .labiodental, "v": .labiodental,
        "s": .sibilant, "z": .sibilant,
        "t": .alveolar, "d": .alveolar, "n": .alveolar, "l": .lateral,
        "k": .velar, "g": .velar, "c": .velar,
        "r": .approximant, "w": .approximant,
        "h": .silence,
    ]
}
