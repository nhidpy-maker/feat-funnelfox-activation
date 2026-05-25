import Foundation

/// Per-blendshape critically-damped spring smoother for the lip-sync mouth
/// shape. Each of the 13 `VisemeWeights` blendshapes has its own time
/// constant so the jaw can move fast (50 ms) while lip rounding lags slow
/// (110 ms) — the way real articulation works.
///
/// One instance is held across the lifetime of an utterance (and beyond,
/// across utterances) by `VoiceManager`. Each frame: set the target from
/// the current viseme recipe + coart blend, call `update(target:dt:)`, read
/// `current` and publish it to `MascotScene`.
struct VisemeSpring {
    private(set) var current: VisemeWeights
    private var velocity: VisemeWeights

    init(initial: VisemeWeights = .silence) {
        self.current = initial
        self.velocity = .zero
    }

    /// Advance every blendshape one tick toward `target`. Each shape uses
    /// its own time constant from `LipSyncTuning`. If `dt` exceeds 100 ms
    /// (e.g. backgrounding/audio interruption), snap to target — large `dt`
    /// would otherwise drive the spring into overshoot from a stale frame.
    mutating func update(target: VisemeWeights, dt: Float) {
        if dt > LipSyncTuning.snapDtThreshold {
            current = target
            velocity = .zero
            return
        }
        Self.tick(&current.jawOpen,         &velocity.jawOpen,         target: target.jawOpen,         tau: LipSyncTuning.tauJaw,         dt: dt)
        Self.tick(&current.mouthClose,      &velocity.mouthClose,      target: target.mouthClose,      tau: LipSyncTuning.tauJaw,         dt: dt)
        Self.tick(&current.mouthSmile,      &velocity.mouthSmile,      target: target.mouthSmile,      tau: LipSyncTuning.tauLipCorner,   dt: dt)
        Self.tick(&current.mouthStretch,    &velocity.mouthStretch,    target: target.mouthStretch,    tau: LipSyncTuning.tauLipCorner,   dt: dt)
        Self.tick(&current.mouthFunnel,     &velocity.mouthFunnel,     target: target.mouthFunnel,     tau: LipSyncTuning.tauLipRound,    dt: dt)
        Self.tick(&current.mouthPucker,     &velocity.mouthPucker,     target: target.mouthPucker,     tau: LipSyncTuning.tauLipRound,    dt: dt)
        Self.tick(&current.mouthShrugUpper, &velocity.mouthShrugUpper, target: target.mouthShrugUpper, tau: LipSyncTuning.tauLipVertical, dt: dt)
        Self.tick(&current.mouthLowerDown,  &velocity.mouthLowerDown,  target: target.mouthLowerDown,  tau: LipSyncTuning.tauLipVertical, dt: dt)
        Self.tick(&current.mouthUpperUp,    &velocity.mouthUpperUp,    target: target.mouthUpperUp,    tau: LipSyncTuning.tauLipVertical, dt: dt)
        Self.tick(&current.mouthDimple,     &velocity.mouthDimple,     target: target.mouthDimple,     tau: LipSyncTuning.tauLipDetail,   dt: dt)
        Self.tick(&current.mouthPress,      &velocity.mouthPress,      target: target.mouthPress,      tau: LipSyncTuning.tauLipDetail,   dt: dt)
        Self.tick(&current.mouthRollLower,  &velocity.mouthRollLower,  target: target.mouthRollLower,  tau: LipSyncTuning.tauLipRoll,     dt: dt)
        Self.tick(&current.mouthRollUpper,  &velocity.mouthRollUpper,  target: target.mouthRollUpper,  tau: LipSyncTuning.tauLipRoll,     dt: dt)
    }

    /// One scalar critically-damped step. Formula: Game Programming Gems 4
    /// (also Unity's `Mathf.SmoothDamp`). omega = 2/tau is the natural angular
    /// frequency at critical damping.
    private static func tick(
        _ x: inout Float, _ vel: inout Float,
        target: Float, tau: Float, dt: Float
    ) {
        let omega = 2.0 / tau
        let xa = omega * dt
        let exp = 1.0 / (1 + xa + 0.48 * xa * xa + 0.235 * xa * xa * xa)
        let change = x - target
        let temp = (vel + omega * change) * dt
        vel = (vel - omega * temp) * exp
        x = target + (change + temp) * exp
    }
}
