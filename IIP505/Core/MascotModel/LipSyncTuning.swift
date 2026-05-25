import Foundation

/// Single source of truth for lip-sync motion tuning. All numbers in this enum
/// are knobs the implementation reads at call time — adjusting any of them
/// does not require code changes elsewhere.
enum LipSyncTuning {
    /// How much of the next vowel's lip-shape (smile/funnel/pucker/stretch)
    /// leaks into a preceding consonant. 0 = no anticipation; 1 = consonant
    /// fully takes the vowel's lip shape.
    static let coartStrength: Float = 0.40

    /// Mouth leads the audio by this much. Larger values compensate for the
    /// natural lag of slow blendshape springs (lip rounding).
    static let lookaheadSec: Double = 0.08

    /// Length of the trailing slice of a word that's forced to silence so
    /// lips visibly close between words.
    static let preWordSilenceSec: Double = 0.06

    /// Any TimedViseme whose actual duration would be below this gets merged
    /// into a neighbor. Below ~50 ms a viseme reads as a flicker, not a shape.
    static let minVisemeSec: Double = 0.050

    /// Used to estimate a word's audible duration from its phoneme count when
    /// computing the min-visible clamp at cache-time (before willSpeakRange
    /// has fired and we don't yet know real durations). 0.10 s/phoneme is a
    /// rough average across CMU-listed words at the synthesizer's default
    /// rate (~95% of system default).
    static let estimatedSecPerPhoneme: Double = 0.10

    /// Cluster entries hold a visible shape across multiple phonemes; weight
    /// them slightly longer than a single consonant.
    static let clusterDurationWeight: Float = 0.50

    // MARK: - Per-shape spring time constants (seconds)
    //
    // Anatomically motivated. Jaw is the heaviest mover but the fastest
    // *response* — moves with vowel onset. Lip rounding (orbicularis oris)
    // is the slowest. Decoupling rates is what makes "boo" pre-round before
    // /b/ closes, since mouthPucker starts moving toward 0.5 ~110 ms before
    // the audio /u/ peak while jawOpen snaps in 50 ms.

    static let tauJaw: Float = 0.050         // jawOpen, mouthClose
    static let tauLipCorner: Float = 0.080   // mouthSmile, mouthStretch
    static let tauLipRound: Float = 0.110    // mouthFunnel, mouthPucker
    static let tauLipVertical: Float = 0.070 // mouthShrugUpper, mouthLowerDown, mouthUpperUp
    static let tauLipDetail: Float = 0.080   // mouthDimple, mouthPress
    static let tauLipRoll: Float = 0.090     // mouthRollLower, mouthRollUpper

    /// Threshold for the spring's "snap-to-target" guard. If a frame's `dt`
    /// exceeds this (e.g. app backgrounded or audio session interrupted),
    /// the spring snaps to target instead of integrating, to avoid the
    /// polynomial approximation overshooting from a stale frame. Calibrated
    /// at 2× tauJaw so a normal-speed jaw spring is well within range.
    static let snapDtThreshold: Float = 0.1
}
