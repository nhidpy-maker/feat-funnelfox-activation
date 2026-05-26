import Combine
import Foundation
import GLTFKit2
import SceneKit
import SwiftUI
import simd

/// Owns the GLB-loaded mascot scene and drives every per-frame
/// animation layer on it. Pure SceneKit — `SCNNode.simdOrientation` for
/// bones, `SCNNode.morpher` for blendshapes. Mirrors the layers from
/// the web app's `useFrame` block in `components/Mascot.tsx`.
@MainActor
final class MascotGLBController: NSObject, ObservableObject,
    SCNSceneRendererDelegate
{

    // MARK: - State the LessonView writes

    /// Held emotion ("smile", "sad", nil). Influences mouth blendshape
    /// bias every frame. Mirrors `heldEmotion` in LessonSession.
    @Published var heldEmotion: String?
    /// One-shot gesture token. Set this and the controller fires the
    /// corresponding micro-animation, then clears itself. Mirrors
    /// `pendingGesture` in LessonSession (`wave_greeting`, `nod_yes`,
    /// `shake_no_soft`, `head_tilt_curious`, …).
    @Published var pendingGesture: String? {
        didSet { if let g = pendingGesture { fireGesture(g) } }
    }
    /// "idle" / "recording" / "thinking" / "speaking". Drives postural
    /// shifts (lean forward when recording, knee bend when thinking).
    @Published var chatState: String = "idle"

    // MARK: - Injected Lipsync State
    @Published var isSpeaking: Bool = false
    @Published var amplitude: Float = 0
    @Published var visemeWeights: VisemeWeights = .silence

    // MARK: - Live light tuning (debug overlay binds to these)

    // ===== STANDARD LIGHTING SPEC ============================
    // Locked-in defaults — saved after the third device-tuning
    // pass (flipped key/fill X, rim → omni + distance, key colour
    // temperature). The Reset button in LessonView mirrors these.
    // Single source of truth for "what the mascot should look like".
    //
    //   Ambient: 352   white
    //   Key:     2314  warm (1.0, 0.92, 0.82), 7412 K,
    //                  pos (0.7, K-Y=1.18, 0.8)               ← right
    //   Fill:    487   cool (0.78, 0.88, 1.0),
    //                  pos (-0.9, 0.6, 0.5)                   ← left
    //   Rim:     13    OMNI near-white (0.95, 0.95, 1.0),
    //                  pos (0.0, 1.05, -0.26), distance 8.51
    //                  (falloff start = 30 % of distance)
    //   IBL:     0.0   off — direct lights carry the image
    //   Rot:     0°
    //   Sat:     0.96  (slight desat to keep skin from looking
    //                   plasticky against the suit)
    // =========================================================
    @Published var ambientOn: Bool = true { didSet { applyAmbient() } }
    @Published var ambientIntensity: CGFloat = 352 { didSet { applyAmbient() } }
    @Published var keyOn: Bool = true { didSet { applyKey() } }
    @Published var keyIntensity: CGFloat = 2314 { didSet { applyKey() } }
    @Published var keyHeight: CGFloat = 1.18 { didSet { applyKeyPosition() } }
    /// Key light color temperature in kelvin. SceneKit multiplies
    /// this with `light.color`, so the rendered hue is
    /// (warm-base × kelvin-shift). 6500 K is SceneKit's neutral
    /// no-op; below = warmer (more red), above = cooler (more blue).
    @Published var keyTemperature: CGFloat = 7412 {
        didSet { applyKeyTemperature() }
    }
    @Published var fillOn: Bool = true { didSet { applyFill() } }
    @Published var fillIntensity: CGFloat = 487 { didSet { applyFill() } }
    @Published var rimOn: Bool = true { didSet { applyRim() } }
    @Published var rimIntensity: CGFloat = 13 { didSet { applyRim() } }
    // Rim light position (world units). Defaults match the saved
    // STANDARD spec — see the comment block at the top of the file.
    // R-X: left(−)/right(+). R-Y: low(−)/high(+). R-Z: forward(+)/back(−).
    @Published var rimX: CGFloat = 0.0 { didSet { applyRimPosition() } }
    @Published var rimY: CGFloat = 1.05 { didSet { applyRimPosition() } }
    @Published var rimZ: CGFloat = -0.26 { didSet { applyRimPosition() } }
    /// Omni-light reach. Small values keep the rim hot-spotted close
    /// to its position; larger values let it wash the whole silhouette.
    /// `attenuationStartDistance` is held at 30 % of this so there's
    /// always a soft falloff arc rather than a hard cutoff.
    @Published var rimDistance: CGFloat = 8.51 { didSet { applyRimDistance() } }
    /// Rim light tint. Defaults to near-white, but the LessonView
    /// samples the backdrop image and writes a context-matched
    /// colour here so the silhouette glow harmonises with the scene.
    @Published var rimColor: UIColor = UIColor(
        red: 0.95,
        green: 0.95,
        blue: 1.0,
        alpha: 1.0
    )
    {
        didSet { applyRimColor() }
    }
    @Published var iblOn: Bool = true { didSet { applyIBL() } }
    @Published var iblIntensity: CGFloat = 0.0 { didSet { applyIBL() } }
    @Published var envRotation: CGFloat = 0 { didSet { applyIBL() } }
    /// 1.0 = unchanged. >1 boosts saturation, <1 desaturates.
    @Published var saturation: CGFloat = 0.96 { didSet { applySaturation() } }

    private lazy var lipSsyncDriver = MascotLipSyncDriver(controller: self)

    private var ambientLightNode: SCNNode?
    private var keyLightNode: SCNNode?
    private var fillLightNode: SCNNode?
    private var rimLightNode: SCNNode?
    private weak var sceneRef: SCNScene?

    func startLipsync(text: String, audioPlayer: any AudioPlayer) {
        lipSsyncDriver.startSyncing(text: text, with: audioPlayer)
    }

    func stopLipsync() {
        lipSsyncDriver.stopSyncing()
    }

    private func applyAmbient() {
        guard let n = ambientLightNode else { return }
        n.light?.intensity = ambientOn ? ambientIntensity : 0
    }
    private func applyKey() {
        guard let n = keyLightNode else { return }
        n.light?.intensity = keyOn ? keyIntensity : 0
    }
    private func applyKeyTemperature() {
        guard let n = keyLightNode else { return }
        n.light?.temperature = keyTemperature
    }
    private func applyKeyPosition() {
        guard let n = keyLightNode else { return }
        // Key now lives on the viewer's RIGHT (X=+0.7) — flipped from
        // the web's −0.7. Fill (cool) moved to the opposite side at
        // the same time, see addLights.
        n.position = SCNVector3(0.7, Float(keyHeight), 0.8)
        n.look(at: SCNVector3(0, 1.0, 0))
    }
    private func applyFill() {
        guard let n = fillLightNode else { return }
        n.light?.intensity = fillOn ? fillIntensity : 0
    }
    private func applyRim() {
        guard let n = rimLightNode else { return }
        n.light?.intensity = rimOn ? rimIntensity : 0
    }
    private func applyRimPosition() {
        guard let n = rimLightNode else { return }
        n.position = SCNVector3(Float(rimX), Float(rimY), Float(rimZ))
        // Omni light has no direction — no look(at:) needed.
    }
    private func applyRimDistance() {
        guard let n = rimLightNode else { return }
        n.light?.attenuationEndDistance = rimDistance
        n.light?.attenuationStartDistance = rimDistance * 0.3
    }
    private func applyRimColor() {
        guard let n = rimLightNode else { return }
        n.light?.color = rimColor
    }
    private func applyIBL() {
        guard let s = sceneRef else { return }
        s.lightingEnvironment.intensity = iblOn ? iblIntensity : 0
        let radians = Float(envRotation * .pi / 180)
        s.lightingEnvironment.contentsTransform =
            SCNMatrix4MakeRotation(radians, 0, 1, 0)
    }

    /// Fragment shader modifier — converts the output color to
    /// grayscale and mixes back toward the original by
    /// `saturationAmount`. 1.0 = pass-through, >1 boosts, 0 =
    /// fully desaturated.
    private static let saturationShader = """
        #pragma arguments
        float saturationAmount;

        #pragma body
        float gray = dot(_output.color.rgb, float3(0.299, 0.587, 0.114));
        _output.color.rgb = mix(float3(gray, gray, gray), _output.color.rgb, saturationAmount);
        """

    /// Attach (or refresh) the saturation shader modifier on every
    /// PBR material under the loaded model. Called once after load
    /// and again every time `saturation` changes.
    private func applySaturation() {
        guard let root = modelRoot else { return }
        let amount = Float(saturation)
        root.enumerateChildNodes { node, _ in
            guard let geom = node.geometry else { return }
            for material in geom.materials {
                if material.shaderModifiers?[.fragment] != Self.saturationShader
                {
                    var mods = material.shaderModifiers ?? [:]
                    mods[.fragment] = Self.saturationShader
                    material.shaderModifiers = mods
                }
                material.setValue(amount, forKey: "saturationAmount")
            }
        }
    }

    // MARK: - Loaded scene + key nodes

    private weak var scnView: SCNView?
    private(set) var scene: SCNScene?
    private(set) var modelRoot: SCNNode?

    // Body bones the idle/posture layers drive.
    private var spine02: SCNNode?
    private var pelvis: SCNNode?
    private var waist: SCNNode?
    private var spine01: SCNNode?
    private var lThigh, rThigh, lFoot, rFoot: SCNNode?

    // Arm chain (arm-aim + one-shot gestures).
    private var lUpperarm, rUpperarm: SCNNode?
    private var lForearm, rForearm: SCNNode?
    private var lHand, rHand: SCNNode?

    /// Finger bones, segmented per-finger. Index 0 = knuckle
    /// (closest to wrist), index 2 = tip joint. Thumb has its own
    /// 2-3 segments. Discovery is name-pattern-based so the rig can
    /// rename slightly without us re-wiring. Empty arrays just mean
    /// that finger wasn't exported in this GLB — the layer skips it.
    private struct FingerSet {
        var thumb: [SCNNode] = []
        var index: [SCNNode] = []
        var middle: [SCNNode] = []
        var ring: [SCNNode] = []
        var pinky: [SCNNode] = []
    }
    private var lFingers = FingerSet()
    private var rFingers = FingerSet()

    // Head + neck (lift + head turn during emotions).
    private var head: SCNNode?
    private var neckTwist01: SCNNode?

    // Captured rest-pose LOCAL rotations (after arm-aim). Per-frame
    // procedural layers always multiply onto these — never write
    // absolute rotations, otherwise the rest pose drifts on every tick.
    private var restRotation: [ObjectIdentifier: simd_quatf] = [:]
    private var restPosition: [ObjectIdentifier: simd_float3] = [:]

    // All nodes whose geometry carries a morpher — driven each frame
    // from VoiceManager's viseme recipe. SceneKit exposes one morpher
    // per `SCNGeometry`, so the head / eyes / teeth / tongue meshes
    // each get their shapes set independently.
    private var morpherNodes: [SCNNode] = []

    // Per-morpher: normalised ARKit-token → that morpher's target index.
    private var morpherIndex: [ObjectIdentifier: [String: Int]] = [:]

    // MARK: - Frame timing

    private var startTime: TimeInterval = 0
    private var lastTime: TimeInterval = 0
    private var leanAmount: Float = 0
    private var kneeBend: Float = 0
    private var fidgetNextAt: Float = 8
    private var fidgetRemaining: Float = 0
    private var fidgetSide: String = "L"

    // One-shot gesture state
    private var gestureName: String?
    private var gestureRemaining: Float = 0
    private var gestureDuration: Float = 1.0

    /// 0..1 blend for the "talking arms" pose — forearms bent up,
    /// upper arms gently swaying — lerped each frame toward 1 while
    /// the mascot is speaking and toward 0 while it's idle / the
    /// user is recording. Smooth lerp so arms don't snap into pose.
    private var talkingArmsActivation: Float = 0

    // — talking-arms drift (gentle rest-pose bias drift so the
    //   neutral hand position isn't always identical)
    private var armPoseDrift: Float = 0  // current 0..1
    private var armPoseDriftTarget: Float = 0
    private var armPoseDriftNextSwitch: Float = 5

    // — punctuation pulse (occasional both-hands lift on a
    //   clause-end beat)
    private var punctRemaining: Float = 0
    private var punctDuration: Float = 0.7
    private var punctNextAt: Float = 4
    private var punctDirection: Float = 1  // +1 lifts, -1 dips (forearm)

    // — auto-fired micro-gesture (small canned moves during longer
    //   speeches: explain / emphasize / soften / tap)
    private var microGestureName: String?
    private var microGestureRemaining: Float = 0
    private var microGestureDuration: Float = 0.9
    private var microGestureNextAt: Float = 6
    private var microGestureSide: String = "R"
    private static let microGestureNames = [
        "explain", "emphasize", "soften", "tap",
    ]

    /// Low-pass-filtered TTS amplitude. The raw value from
    /// VoiceManager updates ~50–100 Hz (every audio buffer) and
    /// spikes on every syllable; feeding it directly to the upper-
    /// arm kick made the whole hand chain rotate per word, which
    /// reads as twitchy. The smoothed value tracks PHRASE-level
    /// loudness instead — a slow follower at ~3 % per frame.
    private var smoothedAmplitude: Float = 0

    // Entrance "walk-in" state. The mascot starts off-screen left,
    // walks to centre with a procedural gait (thigh / arm swings,
    // body bob, pelvis twist), then triggers a `wave_greeting` to
    // close the loop on arrival. Mirrors the backdrop-test page's
    // phase-4 walk-in choreography on the web.
    private var entrancePlaying: Bool = false
    private var entranceElapsed: Float = 0
    private let entranceDuration: Float = 1.8
    // Start ~0.6 world units left of centre. The camera's horizontal
    // viewing half-width at the mascot's depth is ~0.35, so -0.6 puts
    // the mascot fully off-screen left but close enough that the
    // walk-in completes within the entrance duration and the user
    // sees a clear "approaching from offscreen" motion.
    private let entranceStartX: Float = -0.6

    // MARK: - Public attach + load

    func attach(scnView: SCNView) {
        self.scnView = scnView

        if let existingScene = self.scene {
            struct SendableScene: @unchecked Sendable { let obj: SCNScene }
            let safeScene = SendableScene(obj: existingScene)

            Task { @MainActor in
                try? await Task.sleep(nanoseconds: 500_000_000)
                scnView.scene = safeScene.obj
            }

            return
        }

        guard
            let url = Bundle.main.url(
                forResource: "mascot_arkit8",
                withExtension: "glb"
            )
        else {
            NSLog("[MascotGLB] mascot_arkit8.glb not found in bundle")
            return
        }
        NSLog("[MascotGLB] loading %@", url.lastPathComponent)
        
        DispatchQueue.global(qos: .userInitiated).async {
            GLTFAsset.load(with: url, options: [:]) {
                [weak self] _, status, asset, error, _ in
                guard let self else { return }
                if let error {
                    NSLog("[MascotGLB] error %@", "\(error)")
                    return
                }
                guard status == .complete, let asset else {
                    if status != .complete {
                        NSLog("[MascotGLB] status = %d", status.rawValue)
                    }
                    return
                }

                Task.detached {
                    let source = GLTFSCNSceneSource(asset: asset)
                    await MainActor.run {
                        self.installLoaded(source: source)
                    }
                }
            }
        }
        
    }

    @MainActor
    private func installLoaded(source: GLTFSCNSceneSource) {
        guard let scene = source.defaultScene else {
            NSLog("[MascotGLB] no defaultScene")
            return
        }
        self.scene = scene

        // The GLB came from a Blender Z-up export, but glTF requires
        // Y-up so the source already has the correct world axes by the
        // time SceneKit sees it. Model stands at origin with feet on the
        // ground; height is roughly 1.6 in scene units.
        let root = SCNNode()
        root.name = "MascotRoot"
        for child in scene.rootNode.childNodes {
            child.removeFromParentNode()
            root.addChildNode(child)
        }
        scene.rootNode.addChildNode(root)
        self.modelRoot = root

        // Pre-position the mascot off-screen left so the user's very
        // first rendered frame is *not* the mascot sitting at centre.
        // The entrance walk-in lerps X back to 0 after rest pose is
        // captured.
        root.simdPosition = SIMD3<Float>(entranceStartX, 0, 0)
        entranceElapsed = 0
        entrancePlaying = true

        // Dump the SCN node hierarchy so we can confirm whether the
        // GLB's bone names survived GLTFKit2's import (this has caught
        // every "no idle / T-pose" regression so far).
        dumpHierarchy(root, depth: 0, max: 4)

        // Discover bones + morphers (just resolves SCNNode refs, no
        // world-transform reads). The arm-rest pose + rest-rotation
        // capture is deferred until SceneKit has bound the scene to
        // the view — otherwise simdWorldPosition returns identity and
        // the aim math computes a zero direction.
        discoverBones(under: root)
        discoverMorphers(under: root)

        addLights(to: scene)
        applyImageBasedLighting(to: scene)
        addCamera(framing: root, into: scene)
        logMaterialDiagnostics(under: root)
        applySaturation()  // attach the fragment shader modifier

        if let v = scnView { v.scene = scene }

        // Stop any animations GLTFKit2 auto-attached (Walking,
        // Waving, etc. baked in the source). Those would override
        // our per-frame procedural writes on the spine / arm bones.
        stopAllAnimations(root)

        // Defer arm-aim + rest capture by one runloop tick so
        // SCNNode.simdWorldPosition has the correct bind-pose values.
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 16_000_000)
            self.applyArmRestPose()
            self.applyRelaxedFingerCurl()  // before capture so the
            // curl becomes part of rest
            self.captureRestPoses()
            self.restPoseReady = true
            NSLog("[MascotGLB] rest pose applied + captured")
        }

        NSLog(
            "[MascotGLB] installed — bones found: %@, morphers: %d",
            describeBones(),
            morpherNodes.count
        )
    }

    private var restPoseReady = false

    /// Walks the loaded subtree and removes every `SCNAnimationPlayer`
    /// SceneKit attached from the GLB's baked clips. Without this the
    /// auto-playing Walking/Waving tracks fight our procedural writes
    /// every frame.
    private func stopAllAnimations(_ root: SCNNode) {
        var stopped = 0
        root.enumerateHierarchy { node, _ in
            for key in node.animationKeys {
                node.removeAnimation(forKey: key)
                stopped += 1
            }
        }
        NSLog("[MascotGLB] stopped %d baked animations", stopped)
    }

    // MARK: - Bone discovery

    /// Print the SCN tree so we can confirm what node names GLTFKit2
    /// produced. Capped at `max` levels to avoid swamping the log.
    private func dumpHierarchy(_ node: SCNNode, depth: Int, max: Int) {
        let indent = String(repeating: "  ", count: depth)
        let kind: String
        if node.morpher != nil {
            kind = "[morpher]"
        } else if node.skinner != nil {
            kind = "[skinned]"
        } else if node.geometry != nil {
            kind = "[geom]"
        } else {
            kind = ""
        }
        NSLog("[MascotGLB.tree] %@%@ %@", indent, node.name ?? "(nil)", kind)
        if depth >= max { return }
        for c in node.childNodes {
            dumpHierarchy(c, depth: depth + 1, max: max)
        }
    }

    private func discoverBones(under root: SCNNode) {
        // Collect all SCNNodes referenced by any skinner's `bones`
        // array. Some glTF importers wire bones into the skinner but
        // don't re-parent them into the visible scene graph, in which
        // case `childNode(withName:recursively:)` from the scene root
        // returns nil. The skinner array is the authoritative bone
        // list.
        var skinnerBones: [String: SCNNode] = [:]
        root.enumerateHierarchy { node, _ in
            guard let skinner = node.skinner else { return }
            for b in skinner.bones {
                if let n = b.name, skinnerBones[n] == nil {
                    skinnerBones[n] = b
                }
            }
        }
        func find(_ name: String) -> SCNNode? {
            if let n = root.childNode(withName: name, recursively: true) {
                return n
            }
            return skinnerBones[name]
        }
        spine02 = find("Spine02")
        spine01 = find("Spine01")
        pelvis = find("Pelvis")
        waist = find("Waist")
        lThigh = find("L_Thigh")
        rThigh = find("R_Thigh")
        lFoot = find("L_Foot")
        rFoot = find("R_Foot")
        lUpperarm = find("L_Upperarm")
        rUpperarm = find("R_Upperarm")
        lForearm = find("L_Forearm")
        rForearm = find("R_Forearm")
        lHand = find("L_Hand")
        rHand = find("R_Hand")
        head = find("Head")
        neckTwist01 = find("NeckTwist01")
        NSLog("[MascotGLB] skinner-bones discovered: %d", skinnerBones.count)
        discoverFingerBones(skinnerBones)
    }

    /// Pattern-match finger bones out of the skinner bones list.
    /// Looks for names containing "L_" / "R_" prefix + finger keyword
    /// ("Index", "Middle", "Ring", "Pinky", "Thumb") + a trailing
    /// digit (1..3 typically). Result is sorted by that digit so
    /// fingers[0] is the knuckle and fingers[-1] is the tip joint.
    ///
    /// Tolerates whitespace + alternate prefixes per the Arkit12
    /// export gotchas memo (some ring-finger bone names have leading
    /// spaces in the source rig).
    private func discoverFingerBones(_ skinnerBones: [String: SCNNode]) {
        let fingerKeys = ["Thumb", "Index", "Middle", "Ring", "Pinky"]
        for (rawName, node) in skinnerBones {
            let n = rawName.trimmingCharacters(in: .whitespaces)
            let isLeft =
                n.hasPrefix("L_") || n.contains("_L_") || n.contains(".L")
            let isRight =
                n.hasPrefix("R_") || n.contains("_R_") || n.contains(".R")
            guard isLeft || isRight else { continue }
            // Pull trailing digit (the segment number)
            let digits = String(
                n.reversed().prefix(while: { $0.isNumber }).reversed()
            )
            guard !digits.isEmpty, let segment = Int(digits) else { continue }
            for key in fingerKeys where n.localizedCaseInsensitiveContains(key)
            {
                appendFinger(
                    side: isLeft ? "L" : "R",
                    key: key,
                    segment: segment,
                    node: node
                )
                break
            }
        }
        // Sort each finger's segments by segment number (1 first).
        sortFingers(&lFingers)
        sortFingers(&rFingers)
        let counts =
            "L[t=\(lFingers.thumb.count) i=\(lFingers.index.count) m=\(lFingers.middle.count) r=\(lFingers.ring.count) p=\(lFingers.pinky.count)] R[t=\(rFingers.thumb.count) i=\(rFingers.index.count) m=\(rFingers.middle.count) r=\(rFingers.ring.count) p=\(rFingers.pinky.count)]"
        NSLog("[MascotGLB] finger bones: %@", counts)
    }

    private func appendFinger(
        side: String,
        key: String,
        segment: Int,
        node: SCNNode
    ) {
        var f = side == "L" ? lFingers : rFingers
        switch key.lowercased() {
        case "thumb": f.thumb.append(node)
        case "index": f.index.append(node)
        case "middle": f.middle.append(node)
        case "ring": f.ring.append(node)
        case "pinky": f.pinky.append(node)
        default: break
        }
        if side == "L" { lFingers = f } else { rFingers = f }
    }

    private func sortFingers(_ f: inout FingerSet) {
        func byTrailingDigit(_ a: SCNNode, _ b: SCNNode) -> Bool {
            func trailingNum(_ s: String) -> Int {
                Int(
                    String(
                        s.reversed().prefix(while: { $0.isNumber }).reversed()
                    )
                ) ?? 0
            }
            return trailingNum(a.name ?? "") < trailingNum(b.name ?? "")
        }
        f.thumb.sort(by: byTrailingDigit)
        f.index.sort(by: byTrailingDigit)
        f.middle.sort(by: byTrailingDigit)
        f.ring.sort(by: byTrailingDigit)
        f.pinky.sort(by: byTrailingDigit)
    }

    private func describeBones() -> String {
        let pairs: [(String, SCNNode?)] = [
            ("Spine02", spine02), ("Pelvis", pelvis), ("Waist", waist),
            ("Spine01", spine01),
            ("L_Up", lUpperarm), ("R_Up", rUpperarm),
            ("L_Fa", lForearm), ("R_Fa", rForearm),
            ("L_Ha", lHand), ("R_Ha", rHand),
            ("Head", head), ("NeckTwist01", neckTwist01),
            ("L_Thigh", lThigh), ("R_Thigh", rThigh),
            ("L_Foot", lFoot), ("R_Foot", rFoot),
        ]
        return pairs.map { "\($0.0)=\($0.1 != nil ? "✓" : "✗")" }.joined(
            separator: " "
        )
    }

    // MARK: - Morpher discovery

    private func discoverMorphers(under root: SCNNode) {
        morpherNodes.removeAll()
        morpherIndex.removeAll()
        root.enumerateHierarchy { node, _ in
            guard let morpher = node.morpher, !morpher.targets.isEmpty else {
                return
            }
            morpherNodes.append(node)
            var idx: [String: Int] = [:]
            for (i, geom) in morpher.targets.enumerated() {
                let raw = geom.name ?? ""
                if !raw.isEmpty {
                    idx[raw] = i
                    let norm = normalize(raw)
                    if !norm.isEmpty, idx[norm] == nil { idx[norm] = i }
                }
            }
            morpherIndex[ObjectIdentifier(node)] = idx
            NSLog(
                "[MascotGLB] morpher on '%@' — %d targets, sample=%@",
                node.name ?? "?",
                morpher.targets.count,
                idx.keys.prefix(4).joined(separator: ",")
            )
        }
    }

    /// Strip Faceit prefix + trailing digit suffix so different rigs
    /// land on the same lookup token. `faceit_cc_jawOpen` → `jawOpen`,
    /// `jawOpen3` → `jawOpen`.
    private func normalize(_ s: String) -> String {
        var n = s
        if n.hasPrefix("faceit_cc_") { n.removeFirst("faceit_cc_".count) }
        while let l = n.last, l.isNumber { n.removeLast() }
        return n
    }

    // MARK: - Arm rest pose (one-shot at load)

    /// Ports the web's `aimUpperarmDown` / `aimForearmDown` to SceneKit:
    /// compute the bone's world direction (parent→child), pick a target
    /// direction (mostly down, slight outward + slight forward), build
    /// the delta quaternion, and convert back to bone-local. Result:
    /// arms hang naturally instead of T-pose-out.
    private func applyArmRestPose() {
        let outward: Float = 0.25
        let upperFwd: Float = 0.12
        let forearmFwd: Float = 0.25
        aim(
            parent: lUpperarm,
            child: lForearm,
            outwardX: +outward,
            forwardZ: upperFwd
        )
        aim(
            parent: rUpperarm,
            child: rForearm,
            outwardX: -outward,
            forwardZ: upperFwd
        )
        aim(
            parent: lForearm,
            child: lHand,
            outwardX: +outward,
            forwardZ: forearmFwd
        )
        aim(
            parent: rForearm,
            child: rHand,
            outwardX: -outward,
            forwardZ: forearmFwd
        )
        if let neck = neckTwist01 { neck.simdPosition.y += 0.03 }
    }

    /// Relaxed finger curl baked into rest pose. Real hands at rest
    /// curl ~15° on each finger joint — straight-fingered rigs look
    /// frozen / stick-like even before any motion plays. Applied
    /// before `captureRestPoses` so the curl IS the rest pose; later
    /// procedural layers (gesture hand shapes) add deltas on top.
    ///
    /// Thumb gets its own treatment because its anatomy differs:
    /// the proximal joint curls less and at a different axis. The
    /// 15°-per-segment ramp gives the index/middle/ring/pinky a
    /// natural "loose fist" silhouette.
    private func applyRelaxedFingerCurl() {
        applyCurl(to: lFingers, side: .left)
        applyCurl(to: rFingers, side: .right)
    }

    private enum Side { case left, right }

    /// Curls a single finger set. The non-thumb fingers rotate
    /// around the local X axis (knuckle flex) — the sign of the
    /// curl depends on the bone's orientation in the rig, so we
    /// rotate by a positive angle and trust the rig's local space.
    /// If the hand ends up extended rather than curled on a given
    /// export, flip `curlSign`.
    private func applyCurl(to f: FingerSet, side: Side) {
        // Sign empirically discovered: +X on a finger bone in THIS
        // rig curls toward the palm. The previous -X assumption
        // bent fingers backward (toward the back of the hand) which
        // looked unnatural — like the hand was hyper-extended.
        let curlSign: Float = +1
        // Per-segment angle (radians). Knuckle bends more than tip.
        let perSegment: [Float] = [0.28, 0.22, 0.16]  // ~16° / 12° / 9°
        for fingerBones in [f.index, f.middle, f.ring, f.pinky] {
            for (i, bone) in fingerBones.enumerated() {
                let a =
                    (i < perSegment.count ? perSegment[i] : perSegment.last!)
                    * curlSign
                let q = simd_quatf(angle: a, axis: SIMD3<Float>(1, 0, 0))
                bone.simdOrientation = q * bone.simdOrientation
            }
        }
        // Thumb: subtler curl, plus a slight inward yaw so it
        // closes toward the palm rather than sticking out.
        let thumbCurl: [Float] = [0.18, 0.14, 0.10]
        for (i, bone) in f.thumb.enumerated() {
            let pitch =
                (i < thumbCurl.count ? thumbCurl[i] : thumbCurl.last!)
                * curlSign
            let yaw: Float = i == 0 ? (side == .left ? -0.15 : 0.15) : 0
            let qPitch = simd_quatf(angle: pitch, axis: SIMD3<Float>(1, 0, 0))
            let qYaw = simd_quatf(angle: yaw, axis: SIMD3<Float>(0, 1, 0))
            bone.simdOrientation = (qPitch * qYaw) * bone.simdOrientation
        }
    }

    private func aim(
        parent: SCNNode?,
        child: SCNNode?,
        outwardX: Float,
        forwardZ: Float
    ) {
        guard let parent, let child else { return }
        let bp = parent.simdWorldPosition
        let cp = child.simdWorldPosition
        let restDir = simd_normalize(cp - bp)
        guard simd_length_squared(restDir) > 1e-6 else { return }
        // SceneKit world is Y-up after GLB import. "Down" = -Y, mascot
        // faces +Z (toward camera), out-to-side = ±X.
        let target = simd_normalize(SIMD3<Float>(outwardX, -1, forwardZ))
        let delta = simd_quatf(from: restDir, to: target)
        let newWorldQ = delta * parent.simdWorldOrientation
        let parentParentWorldQ =
            parent.parent?.simdWorldOrientation
            ?? simd_quatf(angle: 0, axis: SIMD3<Float>(0, 1, 0))
        parent.simdOrientation = parentParentWorldQ.inverse * newWorldQ
    }

    private func captureRestPoses() {
        let nodes: [SCNNode?] = [
            spine02, spine01, pelvis, waist, head, neckTwist01,
            lThigh, rThigh, lFoot, rFoot,
            lUpperarm, rUpperarm, lForearm, rForearm, lHand, rHand,
        ]
        for case let n? in nodes {
            restRotation[ObjectIdentifier(n)] = n.simdOrientation
            restPosition[ObjectIdentifier(n)] = n.simdPosition
        }
    }

    private func rest(_ node: SCNNode?) -> simd_quatf {
        guard let node, let q = restRotation[ObjectIdentifier(node)] else {
            return simd_quatf(angle: 0, axis: SIMD3<Float>(0, 1, 0))
        }
        return q
    }

    // MARK: - Lights + camera

    private func addLights(to scene: SCNScene) {
        // IBL-dominant + a punchy warm key + a cool rim. Pure IBL
        // alone was too flat; one warm key gave the face shape but
        // not enough separation from the cool airport backdrop.
        // The cool rim from behind helps the silhouette pop and
        // gives the metallic head an aircraft-window highlight on
        // the back-right edge.
        // Cool studio rig — matches the web mascot's tonal look
        // (neutral-to-cool key + strong blue rim, no warm fill).
        // The previous warm key + warm fill made the iOS mascot
        // look like it was standing in sunset light; the web is
        // clearly cool / clinical.

        // Ambient — soft global fill. Matches web `<ambientLight
        // intensity={0.5} color="#ffffff" />`. SceneKit intensity
        // 500 ≈ Three.js 0.5.
        let amb = SCNNode()
        amb.light = SCNLight()
        amb.light?.type = .ambient
        amb.light?.color = UIColor.white
        amb.light?.intensity = ambientOn ? ambientIntensity : 0
        scene.rootNode.addChildNode(amb)
        ambientLightNode = amb

        // Key — warm, front-left. Web: pos (-0.7, 1.0, 0.8),
        // intensity 1.6, color (1.0, 0.92, 0.82). Shadow-casting
        // is what gives the suit its fabric-fold contrast (the
        // jacket's lapels darken into the chest, etc.).
        let key = SCNNode()
        key.light = SCNLight()
        key.light?.type = .directional
        key.light?.color = UIColor(
            red: 1.0,
            green: 0.92,
            blue: 0.82,
            alpha: 1.0
        )
        key.light?.temperature = keyTemperature
        key.light?.intensity = keyOn ? keyIntensity : 0
        key.light?.castsShadow = true
        key.light?.shadowMode = .deferred
        key.light?.shadowSampleCount = 16
        key.light?.shadowRadius = 4
        key.light?.shadowMapSize = CGSize(width: 1024, height: 1024)
        key.light?.shadowColor = UIColor(white: 0, alpha: 0.55)
        // Tighten the orthographic frustum to just the mascot so
        // the shadow map resolution isn't wasted on empty space.
        key.light?.orthographicScale = 1.5
        key.light?.zNear = 0.1
        key.light?.zFar = 6
        key.position = SCNVector3(0.7, Float(keyHeight), 0.8)
        key.look(at: SCNVector3(0, 1.0, 0))
        scene.rootNode.addChildNode(key)
        keyLightNode = key

        // Fill — cool, opposite side (front-right). Web: pos
        // (0.9, 0.6, 0.5), intensity 0.55, color (0.78, 0.88, 1.0).
        let fill = SCNNode()
        fill.light = SCNLight()
        fill.light?.type = .directional
        fill.light?.color = UIColor(
            red: 0.78,
            green: 0.88,
            blue: 1.0,
            alpha: 1.0
        )
        fill.light?.intensity = fillOn ? fillIntensity : 0
        fill.position = SCNVector3(-0.9, 0.6, 0.5)
        fill.look(at: SCNVector3(0, 1.0, 0))
        scene.rootNode.addChildNode(fill)
        fillLightNode = fill

        // Rim — near-white, behind/above. Web: pos (0.2, 1.2, -1.0),
        // intensity 2.4, color (0.95, 0.95, 1.0).
        let rim = SCNNode()
        rim.light = SCNLight()
        // Omni so the R-D (rimDistance) falloff slider is meaningful.
        // A directional light is unaffected by distance / position
        // magnitude; switching to omni gives a real point source with
        // inverse-square falloff modulated by attenuation start/end.
        rim.light?.type = .omni
        rim.light?.color = rimColor
        rim.light?.intensity = rimOn ? rimIntensity : 0
        rim.light?.attenuationStartDistance = rimDistance * 0.3
        rim.light?.attenuationEndDistance = rimDistance
        rim.light?.attenuationFalloffExponent = 2.0
        rim.position = SCNVector3(Float(rimX), Float(rimY), Float(rimZ))
        scene.rootNode.addChildNode(rim)
        rimLightNode = rim
    }

    /// Walk every geometry on the loaded mascot and log its
    /// material state. We need to know whether GLTFKit2 actually
    /// translated the glTF metallic-roughness PBR materials over
    /// to SCNMaterial — if `lightingModel` came back as `.blinn`
    /// or `normal`/`metalness`/`roughness` are nil, then no amount
    /// of light tuning will make the mascot look like the web.
    private func logMaterialDiagnostics(under root: SCNNode) {
        var index = 0
        root.enumerateChildNodes { node, _ in
            guard let geom = node.geometry else { return }
            for material in geom.materials {
                index += 1
                let lm = material.lightingModel.rawValue
                let metalness = material.metalness.contents
                let roughness = material.roughness.contents
                let normal = material.normal.contents
                let diffuse = material.diffuse.contents
                NSLog(
                    "[Mat #\(index)] node=\(node.name ?? "?") model=\(lm) "
                        + "diffuse=\(type(of: diffuse)) "
                        + "metal=\(metalness.map { String(describing: type(of: $0)) } ?? "nil") "
                        + "rough=\(roughness.map { String(describing: type(of: $0)) } ?? "nil") "
                        + "normal=\(normal.map { String(describing: type(of: $0)) } ?? "nil")"
                )
            }
        }
    }

    /// Image-based lighting via a 1k equirectangular HDR studio
    /// map. SceneKit feeds this into every PBR material as the
    /// ambient + reflection source — same role `scene.environment`
    /// plays for three.js on the web build, which is why the web
    /// mascot looked richer than the iOS one without it.
    private func applyImageBasedLighting(to scene: SCNScene) {
        guard
            let url = Bundle.main.url(
                forResource: "mascot_env",
                withExtension: "hdr"
            )
        else {
            NSLog("[MascotGLB] env HDR not found in bundle")
            return
        }
        scene.lightingEnvironment.contents = url
        scene.lightingEnvironment.intensity = iblOn ? iblIntensity : 0
        sceneRef = scene
    }

    /// Auto-frame so the upper torso + face are centred on screen.
    /// Reads the loaded model's bounding box to handle whatever
    /// world-space height the GLB happens to land at.
    private func addCamera(framing root: SCNNode, into scene: SCNScene) {
        let (minV, maxV) = root.boundingBox
        let height = max(0.001, maxV.y - minV.y)
        // Frame: head fully visible at top, body down to ~belt at
        // the bottom. `viewportHeight = 0.68 × model height` shows
        // about two-thirds of the model; `targetY = 0.7` keeps the
        // face in the upper third so the eyes are where the user
        // looks first. (Previously 0.55/0.78 cropped the suit;
        // 0.80/0.65 went too wide and exposed the legs.)
        let targetY = minV.y + height * 0.84
        let fov: Float = 32
        let half = tan(fov * .pi / 360.0)
        let viewportHeight = height * 0.68
        let distance: Float = viewportHeight / (2 * half) * 1.4
        let cam = SCNNode()
        cam.camera = SCNCamera()
        cam.camera?.fieldOfView = CGFloat(fov)
        cam.camera?.zNear = 0.05
        cam.camera?.zFar = 20
        // HDR pipeline so the IBL-lit PBR materials don't clip into
        // sRGB before tone-mapping. `wantsExposureAdaptation = false`
        // pins the exposure so the mascot doesn't dynamically dim as
        // a bright reply text appears on screen.
        cam.camera?.wantsHDR = true
        cam.camera?.wantsExposureAdaptation = false
        // Slight positive offset gives the highlights a brighter
        // roll without overall over-exposure.
        cam.camera?.exposureOffset = 0.15
        cam.camera?.minimumExposure = -2
        cam.camera?.maximumExposure = 2
        cam.position = SCNVector3(0, targetY, distance)
        cam.look(at: SCNVector3(0, targetY - height * 0.05, 0))
        cam.name = "MascotCamera"
        scene.rootNode.addChildNode(cam)
        scnView?.pointOfView = cam
        NSLog(
            "[MascotGLB] camera bbox y=[%.2f,%.2f] target=%.2f dist=%.2f",
            minV.y,
            maxV.y,
            targetY,
            distance
        )
    }

    // MARK: - SCNSceneRendererDelegate (per-frame)

    nonisolated func renderer(
        _ renderer: any SCNSceneRenderer,
        updateAtTime time: TimeInterval
    ) {
        Task { @MainActor [weak self] in
            guard let self = self, self.scnView != nil else { return }
            self.tick(time: time)
        }
    }

    private func tick(time: TimeInterval) {
        if startTime == 0 { startTime = time }
        let t = Float(time - startTime)
        let dt = lastTime == 0 ? Float(1.0 / 60.0) : Float(time - lastTime)
        lastTime = time

        // Lipsync runs immediately — morphers don't depend on rest
        // pose. Body / posture / gesture layers all multiply onto the
        // captured rest rotations, so hold off until they're real.
        lipsync()
        guard restPoseReady else { return }
        // Entrance owns the body until the walk-in completes; idle /
        // posture / gesture layers resume after it finishes.
        if entranceLayer(dt: dt) { return }
        idleBody(t: t)
        posture(dt: dt)
        naturalArms(t: t, dt: dt)
        oneShotGesture(dt: dt)
    }

    // MARK: - Talking arms (gentle gesticulation while speaking)

    /// Animates upper arms + forearms + hands away from the dead-
    /// straight rest pose while the mascot is speaking, so the hands
    /// don't read as a stiff statue. Three layered things:
    ///
    ///   1. **Blend factor** — `talkingArmsActivation` lerps to 1.0
    ///      while speaking and back to 0 otherwise (4 % per frame).
    ///      Multiplies into every offset below so transitions are
    ///      smooth and the layer is invisible when not talking.
    ///   2. **Pose bias** — at full activation the forearms bend up
    ///      ~22° (hands rise toward mid-belly) and the upper arms
    ///      tilt slightly outward (~5°) so the arms don't hug the
    ///      torso. This is the "ready to gesture" silhouette.
    ///   3. **Continuous sway** — slow ~0.45 Hz sine on both upper
    ///      arms (out of phase) plus a softer wrist wobble, so the
    ///      arms move with the speech rhythm without ever looking
    ///      like a single repeating gesture.
    ///
    /// Runs BEFORE `oneShotGesture`, so a fired gesture (wave, nod,
    /// etc.) still wins on whichever bones it overrides — typical
    /// case is the right arm during a wave, while the left arm
    /// continues swaying with this layer.
    private func naturalArms(t: Float, dt: Float) {
        // The session's `phase` enum never sets `.speaking` in the
        // current LessonSession (only `.idle`, `.recording`,
        // `.thinking`), so reading `chatState == "speaking"` would
        // never activate the layer. Use VoiceManager.shared.isSpeaking
        // directly — it's the real signal for "TTS audio is playing
        // right now" and updates the moment the first audio buffer
        // is scheduled.
        let speaking = self.isSpeaking
        let target: Float = speaking ? 1.0 : 0.0
        talkingArmsActivation += (target - talkingArmsActivation) * 0.04
        let a = talkingArmsActivation
        guard a > 0.005 else { return }  // skip when basically off

        // ─── 5. Rest-pose bias drift ─────────────────────────────
        // The neutral hand position drifts slowly between two
        // presets (hands lower / hands near hip) so the mascot
        // never looks like it's frozen in a single "ready pose".
        // The drift target flips every 5–9s during speech.
        if t >= armPoseDriftNextSwitch {
            armPoseDriftTarget = armPoseDriftTarget < 0.5 ? 1 : 0
            armPoseDriftNextSwitch = t + Float.random(in: 5...9)
        }
        armPoseDrift += (armPoseDriftTarget - armPoseDrift) * 0.02

        // Bias values lerp between bias A (hands lower) and B (hands
        // closer to mid-belly).
        // Sign flipped: +X is the correct flex direction on this
        // rig's forearm bones (rotates the hand UP toward the
        // chest). Was -X which bent the forearm BACKWARD behind
        // the body — the "wrong direction" the user reported.
        let elbowBendBase = lerp(0.32, 0.44, armPoseDrift) * a
        let upperTiltBase = -lerp(0.06, 0.12, armPoseDrift) * a

        // ─── 2. Multi-frequency sway ─────────────────────────────
        // Sum of three sines at incommensurate frequencies + offset
        // phases so the visible motion never repeats. Adds up to
        // approximately the same amplitude as a single sine.
        func multiSway(_ basePhase: Float, mirror: Bool) -> Float {
            let p1 = basePhase
            let p2 = basePhase * 0.67 / 0.32 + (mirror ? 1.4 : 0)
            let p3 = basePhase * 1.30 / 0.32 + (mirror ? 2.1 : 0)
            return sin(p1) * 0.6 + sin(p2) * 0.3 + sin(p3) * 0.1
        }
        let basePhase = t * 2 * .pi * 0.32
        let leftSway = multiSway(basePhase, mirror: false) * 0.05 * a
        // ─── 1+5. Asymmetric dominance ───────────────────────────
        // Right arm gets 1.3× amplitude — real talkers favour one
        // side. The dominant side also responds more strongly to
        // amplitude beats below.
        let rightSway =
            multiSway(basePhase + .pi, mirror: true) * 0.05 * a * 1.3

        // ─── 1. Amplitude-driven beats ───────────────────────────
        // Low-pass-smoothed TTS amplitude → gentle upward kick on
        // the upper arms over PHRASE-level loudness, not per
        // syllable. Coefficient ~3 % per frame means ~30 frames
        // (~0.5 s at 60 fps) to follow a step change — tracks the
        // rise and fall of sentences rather than each word, so the
        // hand chain stops twitching with every phoneme.
        let rawAmp = max(0, min(1, self.amplitude))
        smoothedAmplitude += (rawAmp - smoothedAmplitude) * 0.03
        // Halved gain (was 0.08) since the kick is now phrase-level
        // — at full smoothed-amp it's ~2.3° on the upper arm,
        // visible but never twitchy.
        let beatLeft = -smoothedAmplitude * 0.04 * a
        let beatRight = -smoothedAmplitude * 0.04 * a * 1.3
        let wristWobble = sin(t * 2 * .pi * 0.55) * 0.08 * a

        // ─── 3. Punctuation pulse ────────────────────────────────
        // Every 3–6 s during speech, both hands briefly raise
        // together (sin envelope) to mark a clause-end beat.
        if speaking, t >= punctNextAt, punctRemaining <= 0 {
            punctRemaining = punctDuration
            punctNextAt = t + Float.random(in: 3...6)
            punctDirection = Bool.random() ? 1 : -1
        }
        var pulseLift: Float = 0
        if punctRemaining > 0 {
            punctRemaining -= dt
            let progress = 1 - max(0, punctRemaining / punctDuration)
            pulseLift = sin(progress * .pi) * 0.10 * a * punctDirection
        }

        // ─── 4. Auto-fired micro-gestures ────────────────────────
        // Every 5–10s during long speeches, pick a small canned
        // move and apply it on TOP of the base pose. Skips when a
        // one-shot gesture (wave/nod/shake) is already running.
        if speaking, microGestureName == nil, gestureRemaining <= 0,
            t >= microGestureNextAt
        {
            microGestureName = Self.microGestureNames.randomElement()
            microGestureRemaining = microGestureDuration
            microGestureSide = Bool.random() ? "L" : "R"
            microGestureNextAt = t + Float.random(in: 5...10)
        }
        var microL = ArmDelta.zero
        var microR = ArmDelta.zero
        if microGestureRemaining > 0, let g = microGestureName {
            microGestureRemaining -= dt
            let progress =
                1 - max(0, microGestureRemaining / microGestureDuration)
            let env = sin(progress * .pi) * a  // 0→1→0
            (microL, microR) = microGestureDeltas(
                name: g,
                env: env,
                side: microGestureSide
            )
            if microGestureRemaining <= 0 {
                microGestureName = nil
            }
        }

        // ─── Compose & apply ─────────────────────────────────────
        if let u = lUpperarm {
            let q = simd_quatf(
                angle: upperTiltBase + leftSway + beatLeft + pulseLift
                    + microL.upper,
                axis: SIMD3<Float>(1, 0, 0)
            )
            u.simdOrientation = q * rest(u)
        }
        if let u = rUpperarm {
            let q = simd_quatf(
                angle: upperTiltBase + rightSway + beatRight + pulseLift
                    + microR.upper,
                axis: SIMD3<Float>(1, 0, 0)
            )
            u.simdOrientation = q * rest(u)
        }
        if let f = lForearm {
            let q = simd_quatf(
                angle: elbowBendBase + microL.forearm,
                axis: SIMD3<Float>(1, 0, 0)
            )
            f.simdOrientation = q * rest(f)
        }
        if let f = rForearm {
            let q = simd_quatf(
                angle: elbowBendBase + microR.forearm,
                axis: SIMD3<Float>(1, 0, 0)
            )
            f.simdOrientation = q * rest(f)
        }
        // Wrist axis is Z (twist / palm-roll), NOT X (pitch). X-axis
        // wrist motion reads as the hand nodding which looks weird;
        // Z-axis is the natural "rolling the wrist to expose the
        // palm" motion talkers use.
        if let h = lHand {
            let q = simd_quatf(
                angle: wristWobble + microL.wrist,
                axis: SIMD3<Float>(0, 0, 1)
            )
            h.simdOrientation = q * rest(h)
        }
        if let h = rHand {
            let q = simd_quatf(
                angle: -wristWobble + microR.wrist,
                axis: SIMD3<Float>(0, 0, 1)
            )
            h.simdOrientation = q * rest(h)
        }

        // ─── 3. Per-gesture hand shapes ──────────────────────────
        applyMicroGestureHandShape(
            name: microGestureName,
            progressEnv: microGestureRemaining > 0
                ? sin((1 - microGestureRemaining / microGestureDuration) * .pi)
                : 0,
            side: microGestureSide,
            blend: a
        )
    }

    /// Overlays finger curl variations on top of the rest curl so
    /// each micro-gesture changes the hand SHAPE in addition to the
    /// arm motion. Reads:
    ///
    ///   • explain  → fingers gently extend (open palm)
    ///   • emphasize → fingers tighten (closed-ish loose fist)
    ///   • soften   → fingers spread + slight extension
    ///   • tap      → dominant index extends straight, others curl tighter
    ///
    /// Multiplier `blend` is the global talkingArmsActivation so the
    /// hand shape fades with everything else when speech ends.
    private func applyMicroGestureHandShape(
        name: String?,
        progressEnv env: Float,
        side: String,
        blend: Float
    ) {
        guard let name, env > 0.001 else { return }
        let amp = env * blend  // 0..1 final amplitude
        switch name {
        case "explain":
            extendFingers(amount: amp * 0.20)  // both hands open
        case "emphasize":
            tightenFingers(amount: amp * 0.18)  // both hands tense
        case "soften":
            extendFingers(amount: amp * 0.12)
            spreadFingers(amount: amp * 0.10)  // splay slightly
        case "tap":
            // Dominant hand: index extends, others stay/curl more
            let activeSide: Side = side == "L" ? .left : .right
            extendOneFinger(
                side: activeSide,
                which: .index,
                amount: amp * 0.30
            )
            tightenFingers(
                side: activeSide,
                except: .index,
                amount: amp * 0.15
            )
        default: break
        }
    }

    private enum FingerName { case thumb, index, middle, ring, pinky }

    private func fingersOf(_ side: Side, _ which: FingerName) -> [SCNNode] {
        let set = side == .left ? lFingers : rFingers
        switch which {
        case .thumb: return set.thumb
        case .index: return set.index
        case .middle: return set.middle
        case .ring: return set.ring
        case .pinky: return set.pinky
        }
    }

    /// Rotates non-thumb fingers in the EXTEND direction (opposite
    /// the rest curl, which is +X in this rig) by `amount` radians
    /// per segment.
    private func extendFingers(amount: Float) {
        for side in [Side.left, .right] {
            for which in [FingerName.index, .middle, .ring, .pinky] {
                for bone in fingersOf(side, which) {
                    let q = simd_quatf(
                        angle: -amount,
                        axis: SIMD3<Float>(1, 0, 0)
                    )
                    bone.simdOrientation = q * rest(bone)
                }
            }
        }
    }

    /// Adds more curl on top of rest — tightens the hand toward a
    /// closed shape. Both hands by default; pass a specific side +
    /// excluded finger for one-handed gestures (e.g. "tap" needs
    /// the index to stay extended while others tighten).
    private func tightenFingers(
        amount: Float,
        side: Side? = nil,
        except excluded: FingerName? = nil
    ) {
        let sides: [Side] = side.map { [$0] } ?? [.left, .right]
        let fingers: [FingerName] = [.index, .middle, .ring, .pinky]
            .filter { $0 != excluded }
        for s in sides {
            for which in fingers {
                for bone in fingersOf(s, which) {
                    let q = simd_quatf(
                        angle: amount,
                        axis: SIMD3<Float>(1, 0, 0)
                    )
                    bone.simdOrientation = q * rest(bone)
                }
            }
        }
    }

    /// Overload for tightenFingers without the `side` arg — keeps
    /// the call sites cleaner.
    private func tightenFingers(side: Side, except: FingerName, amount: Float) {
        tightenFingers(amount: amount, side: side, except: except)
    }

    /// Spreads fingers by rotating each one slightly around Y so
    /// they fan out from the palm. Index goes outward, pinky goes
    /// more outward.
    private func spreadFingers(amount: Float) {
        for side in [Side.left, .right] {
            let dirSign: Float = side == .left ? 1 : -1
            // Outward amount grows linearly from index → pinky
            let fingers: [(FingerName, Float)] = [
                (.index, 0.3), (.middle, 0.6), (.ring, 0.9), (.pinky, 1.2),
            ]
            for (which, scale) in fingers {
                for bone in fingersOf(side, which) {
                    let q = simd_quatf(
                        angle: amount * scale * dirSign,
                        axis: SIMD3<Float>(0, 1, 0)
                    )
                    bone.simdOrientation = q * bone.simdOrientation
                }
            }
        }
    }

    /// Extends a SPECIFIC finger on a specific hand — used for "tap"
    /// (index extends, others curl).
    private func extendOneFinger(side: Side, which: FingerName, amount: Float) {
        for bone in fingersOf(side, which) {
            let q = simd_quatf(angle: -amount, axis: SIMD3<Float>(1, 0, 0))
            bone.simdOrientation = q * rest(bone)
        }
    }

    /// Per-arm rotation deltas added on TOP of the base sway. Stored
    /// as one struct per arm so each micro-gesture can shape both
    /// independently (asymmetric moves like a one-handed flick).
    private struct ArmDelta {
        var upper: Float
        var forearm: Float
        var wrist: Float
        static let zero = ArmDelta(upper: 0, forearm: 0, wrist: 0)
    }

    /// Map a micro-gesture name to the per-arm delta at `env` (the
    /// 0→1→0 sine envelope). `side` selects which arm carries the
    /// motion for asymmetric gestures.
    private func microGestureDeltas(name: String, env: Float, side: String)
        -> (l: ArmDelta, r: ArmDelta)
    {
        switch name {
        case "explain":
            // Both forearms roll slightly outward and back — the
            // classic "let me explain" palm-rotation gesture.
            return (
                ArmDelta(upper: 0, forearm: -env * 0.10, wrist: env * 0.06),
                ArmDelta(upper: 0, forearm: -env * 0.10, wrist: -env * 0.06)
            )
        case "emphasize":
            // Both upper arms briefly push forward — a punch on
            // a stressed word, then return.
            return (
                ArmDelta(upper: -env * 0.10, forearm: -env * 0.05, wrist: 0),
                ArmDelta(upper: -env * 0.10, forearm: -env * 0.05, wrist: 0)
            )
        case "soften":
            // Palms up shrug — forearms tilt back, wrists flick
            // upward briefly. Reads as conciliatory.
            return (
                ArmDelta(
                    upper: -env * 0.04,
                    forearm: env * 0.12,
                    wrist: env * 0.10
                ),
                ArmDelta(
                    upper: -env * 0.04,
                    forearm: env * 0.12,
                    wrist: -env * 0.10
                )
            )
        case "tap":
            // Brief downward wrist flick on the dominant side
            // (like counting off a point or marking a beat).
            if side == "L" {
                return (
                    ArmDelta(upper: 0, forearm: 0, wrist: env * 0.14),
                    ArmDelta.zero
                )
            } else {
                return (
                    ArmDelta.zero,
                    ArmDelta(upper: 0, forearm: 0, wrist: -env * 0.14)
                )
            }
        default:
            return (ArmDelta.zero, ArmDelta.zero)
        }
    }

    /// Tiny lerp helper for the rest-pose drift bias.
    private func lerp(_ a: Float, _ b: Float, _ t: Float) -> Float {
        a + (b - a) * t
    }

    // MARK: - Entrance walk-in

    /// Returns `true` while the entrance owns the body — callers
    /// should skip the idle / posture / gesture layers that frame.
    /// On completion fires a `wave_greeting` so the mascot arrives,
    /// faces the user, and waves hello.
    private func entranceLayer(dt: Float) -> Bool {
        guard entrancePlaying else { return false }
        entranceElapsed += dt
        let p = min(1, entranceElapsed / entranceDuration)
        let eased = 1 - pow(1 - p, 2)  // ease-out quad

        // Walk-cycle phase — 1.6 steps/sec, which over a 1.8s
        // entrance gives ~3 strides. Slower than the previous 2 Hz
        // so the gait reads as a deliberate confident approach
        // rather than a frantic jog.
        let stepPhase = entranceElapsed * 2 * .pi * 1.6
        let bob = sin(stepPhase * 2) * 0.010  // halved — previous 0.018 felt floaty

        // Envelope: fade the limb-swing amplitude in over the first
        // 20% of the entrance and out over the last 25%. The mascot
        // starts and ends in its rest pose, so there's no abrupt
        // pose jump at the entrance boundaries — the previous version
        // started/ended at full amplitude which looked like the legs
        // were "snapping" into place. Sine-shaped curve so the
        // envelope itself has smooth derivative.
        let envIn: Float = p < 0.20 ? sin((p / 0.20) * .pi / 2) : 1
        let envOut: Float = p > 0.75 ? sin(((1 - p) / 0.25) * .pi / 2) : 1
        let env = min(envIn, envOut)

        if let r = modelRoot {
            let x = entranceStartX * (1 - eased)
            r.simdPosition = SIMD3<Float>(x, bob * env, 0)
        }

        // Thigh swing for the walking gait. Halved amplitude from
        // the original puppet-flail.
        let thighSwing: Float = sin(stepPhase) * 0.16 * env

        if let l = lThigh {
            let q = simd_quatf(angle: thighSwing, axis: SIMD3<Float>(1, 0, 0))
            l.simdOrientation = q * rest(l)
        }
        if let r = rThigh {
            let q = simd_quatf(angle: -thighSwing, axis: SIMD3<Float>(1, 0, 0))
            r.simdOrientation = q * rest(r)
        }
        // Walk-in arm swing intentionally removed. The X-axis
        // rotation on this rig made the arms swing laterally
        // (sideways from the body) rather than forward/back, which
        // read as a stiff-armed shuffle. Leaving the arms at rest
        // pose during the walk-in looks more natural; the
        // `naturalArms` layer takes over the instant TTS starts
        // playing after arrival.
        if let pel = pelvis {
            // Subtle hip twist — half the previous magnitude so the
            // body doesn't read as wagging.
            let twist = sin(stepPhase) * 0.05 * env
            let q = simd_quatf(angle: twist, axis: SIMD3<Float>(0, 1, 0))
            pel.simdOrientation = q * rest(pel)
        }

        if p >= 1 {
            entrancePlaying = false
            if let r = modelRoot {
                r.simdPosition = SIMD3<Float>(0, 0, 0)
            }
            // Schedule the greeting gesture on the next runloop tick
            // so the publisher write doesn't happen mid-frame.
            DispatchQueue.main.async { [weak self] in
                self?.pendingGesture = "wave_greeting"
            }
        }
        return true
    }

    // MARK: - Idle body (breathing / pelvis / waist / foot fidget)

    private func idleBody(t: Float) {
        if let s = spine02 {
            let phase = t * 2 * .pi * 0.25
            let tiltX = sin(phase) * 0.015
            let q = simd_quatf(angle: tiltX, axis: SIMD3<Float>(1, 0, 0))
            s.simdOrientation = q * rest(s)
            let scaleS = 1 + sin(phase) * 0.012
            s.simdScale = SIMD3<Float>(scaleS, 1, scaleS)
        }
        if let p = pelvis {
            let phase = t * 2 * .pi * 0.15
            let roll = sin(phase) * 0.010
            let q = simd_quatf(angle: roll, axis: SIMD3<Float>(0, 0, 1))
            p.simdOrientation = q * rest(p)
        }
        if let w = waist {
            let phase = t * 2 * .pi * 0.13 + 0.6
            let yaw = sin(phase) * 0.012
            let q = simd_quatf(angle: yaw, axis: SIMD3<Float>(0, 1, 0))
            w.simdOrientation = q * rest(w)
        }
        // Foot fidget — random toe lift every 20-40s
        if fidgetRemaining > 0 {
            fidgetRemaining -= 1.0 / 60.0
        } else if t >= fidgetNextAt {
            fidgetRemaining = 0.55
            fidgetSide = Bool.random() ? "L" : "R"
            fidgetNextAt = t + 0.55 + Float.random(in: 20...40)
        }
        let env: Float =
            fidgetRemaining > 0
            ? sin((1 - fidgetRemaining / 0.55) * .pi) : 0
        let lLift: Float = (fidgetSide == "L" ? env : 0) * 0.10
        let rLift: Float = (fidgetSide == "R" ? env : 0) * 0.10
        if let f = lFoot {
            let q = simd_quatf(angle: lLift, axis: SIMD3<Float>(1, 0, 0))
            f.simdOrientation = q * rest(f)
        }
        if let f = rFoot {
            let q = simd_quatf(angle: rLift, axis: SIMD3<Float>(1, 0, 0))
            f.simdOrientation = q * rest(f)
        }
    }

    // MARK: - Posture (state-driven lean + knee bend)

    private func posture(dt: Float) {
        let leanTarget: Float = (chatState == "recording") ? 1 : 0
        leanAmount += (leanTarget - leanAmount) * 0.04
        if let s = spine01 {
            let pitch = -leanAmount * 0.12
            let q = simd_quatf(angle: pitch, axis: SIMD3<Float>(1, 0, 0))
            s.simdOrientation = q * rest(s)
        }
        let kneeTarget: Float
        switch chatState {
        case "thinking": kneeTarget = 1
        case "speaking": kneeTarget = 0
        default: kneeTarget = 0.25
        }
        kneeBend += (kneeTarget - kneeBend) * 0.04
        let thighPitch = -kneeBend * 0.06
        for thigh in [lThigh, rThigh] {
            if let t = thigh {
                let q = simd_quatf(
                    angle: thighPitch,
                    axis: SIMD3<Float>(1, 0, 0)
                )
                t.simdOrientation = q * rest(t)
            }
        }
    }

    // MARK: - One-shot gestures

    private func fireGesture(_ name: String) {
        gestureName = name
        switch name {
        case "wave_greeting": gestureDuration = 1.6
        case "nod_yes": gestureDuration = 0.9
        case "shake_no_soft": gestureDuration = 1.1
        case "head_tilt_curious": gestureDuration = 0.9
        case "hand_to_chin_thinking": gestureDuration = 1.4
        default: gestureDuration = 1.0
        }
        gestureRemaining = gestureDuration
        // Auto-clear so consecutive identical gestures still fire.
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 200_000_000)
            self.pendingGesture = nil
        }
    }

    private func oneShotGesture(dt: Float) {
        guard gestureRemaining > 0, let name = gestureName else { return }
        gestureRemaining -= dt
        let progress = 1 - max(0, gestureRemaining / gestureDuration)
        let env: Float = sin(progress * .pi)  // 0 → 1 → 0
        switch name {
        case "wave_greeting":
            // Friendly hand-wave: upper arm lifts laterally (Z axis
            // abduction — the natural shoulder motion for raising
            // the arm out to the side), forearm BENDS UP at the
            // elbow so the hand is around shoulder height, then the
            // hand swishes side-to-side at the wrist. Previously the
            // wave used X-axis pitch which pushed the arm FORWARD
            // (like a salute/reach), and the forearm did a Z-axis
            // roll instead of a bend — combined it looked like a
            // stiff zombie reach.
            if let up = rUpperarm {
                // Lateral lift (~50°) via Z — much more natural
                // wave silhouette than the old X-axis forward push.
                let lift = env * 0.85
                let q = simd_quatf(angle: -lift, axis: SIMD3<Float>(0, 0, 1))
                up.simdOrientation = q * rest(up)
            }
            if let fa = rForearm {
                // Elbow flex (+X, the corrected direction) so the
                // hand sits up near the head, then the hand does the
                // actual wave motion below.
                let bend: Float = env * 1.0
                let q = simd_quatf(angle: bend, axis: SIMD3<Float>(1, 0, 0))
                fa.simdOrientation = q * rest(fa)
            }
            if let h = rHand {
                // Hand waves side-to-side at the wrist (Y axis) —
                // 3 swishes over the gesture duration, smaller arc.
                let wave = sin(progress * .pi * 3) * env * 0.35
                let q = simd_quatf(angle: wave, axis: SIMD3<Float>(0, 1, 0))
                h.simdOrientation = q * rest(h)
            }
        case "nod_yes":
            if let h = head {
                let nod = -sin(progress * .pi * 2) * 0.20 * env
                let q = simd_quatf(angle: nod, axis: SIMD3<Float>(1, 0, 0))
                h.simdOrientation = q * rest(h)
            }
        case "shake_no_soft":
            if let h = head {
                let shake = sin(progress * .pi * 3) * 0.18 * env
                let q = simd_quatf(angle: shake, axis: SIMD3<Float>(0, 1, 0))
                h.simdOrientation = q * rest(h)
            }
        case "head_tilt_curious":
            if let h = head {
                let tilt = env * 0.22
                let q = simd_quatf(angle: tilt, axis: SIMD3<Float>(0, 0, 1))
                h.simdOrientation = q * rest(h)
            }
        default: break
        }
        if gestureRemaining <= 0 {
            gestureName = nil
            gestureRemaining = 0
        }
    }

    // MARK: - Lipsync (blendshapes)

    private func lipsync() {
        // Build the target dict every frame keyed by normalised ARKit
        // token. Reads VoiceManager.shared like the RealityKit path did.
        var target: [String: Float] = [:]

        // Pin tongue to zero every frame. The GLB ships with a
        // tongueOut blendshape that defaults to a small non-zero
        // bake in the source rig; since our lipsync recipe never
        // touches it, the value would otherwise drift / persist and
        // poke the tongue mesh forward through the lips during big
        // jaw openings. Setting it explicitly to 0 on every frame
        // is the simplest correct fix — also defensively covers the
        // common name variants in case different exports rename it.
        target["tongueOut"] = 0
        target["tongue_out"] = 0
        target["TongueOut"] = 0
        target["mouthTongueOut"] = 0

        // Blink every 3.5s, ~150ms duration.
        let t = Float(lastTime - startTime)
        let blinkPhase = t.truncatingRemainder(dividingBy: 3.5)
        let blink: Float =
            blinkPhase < 0.15 ? Float(1.0 - blinkPhase / 0.15) : 0
        target["eyeBlinkLeft"] = blink
        target["eyeBlinkRight"] = blink

        let isSpeaking = self.isSpeaking
        let amp = self.amplitude
        let vw = self.visemeWeights
        if isSpeaking {
            // Clamp jaw at 0.85 to keep the mouth from opening so wide
            // that the tongue / inner-teeth mesh becomes visible
            // through gaps in the lower-lip topology. ampGain stays
            // 0.5–1.15 so loud syllables still pop more than quiet
            // ones; the final product is clamped below.
            let ampGain = max(0.5, min(1.15, 0.5 + amp))
            // Jaw clamp lowered 0.85 → 0.70 — wider openings let
            // the tongue mesh poke through gaps in the lower-lip
            // ring on certain vowels. 0.70 still reads as a clearly
            // open mouth on "ahh" / "ooo" but stays under the
            // breakdown point.
            target["jawOpen"] = min(0.70, vw.jawOpen * ampGain)
            target["mouthClose"] = vw.mouthClose
            target["mouthSmileLeft"] = vw.mouthSmile
            target["mouthSmileRight"] = vw.mouthSmile
            target["mouthFunnel"] = vw.mouthFunnel
            target["mouthPucker"] = vw.mouthPucker
            target["mouthShrugUpper"] = vw.mouthShrugUpper
            target["mouthLowerDownLeft"] = vw.mouthLowerDown
            target["mouthLowerDownRight"] = vw.mouthLowerDown
            target["mouthUpperUpLeft"] = vw.mouthUpperUp
            target["mouthUpperUpRight"] = vw.mouthUpperUp
            target["mouthStretchLeft"] = vw.mouthStretch
            target["mouthStretchRight"] = vw.mouthStretch
            target["mouthDimpleLeft"] = vw.mouthDimple
            target["mouthDimpleRight"] = vw.mouthDimple
            target["mouthPressLeft"] = vw.mouthPress
            target["mouthPressRight"] = vw.mouthPress
            target["mouthRollLower"] = vw.mouthRollLower
            target["mouthRollUpper"] = vw.mouthRollUpper
        } else {
            target["jawOpen"] = Float(
                (sin(Double(t) * .pi * 2 / 4.0) + 1) * 0.5 * 0.10
            )
        }

        // Held emotion overlays a constant smile/sad bias.
        switch heldEmotion {
        case "smile":
            target["mouthSmileLeft"] = max(target["mouthSmileLeft"] ?? 0, 0.5)
            target["mouthSmileRight"] = max(target["mouthSmileRight"] ?? 0, 0.5)
        case "sad":
            target["mouthFrownLeft"] = 0.5
            target["mouthFrownRight"] = 0.5
        default: break
        }

        // Brow raise — gentle ambient breathing on the face.
        target["browInnerUp"] = Float(
            (sin(Double(t) * .pi * 2 / 5.5) + 1) * 0.5 * 0.20
        )

        // Apply per morpher using THAT morpher's name index.
        for node in morpherNodes {
            guard let morpher = node.morpher,
                let idx = morpherIndex[ObjectIdentifier(node)]
            else { continue }
            for (token, value) in target {
                if let i = idx[token] {
                    morpher.setWeight(CGFloat(value), forTargetAt: i)
                }
            }
            // Defensive sweep: force any morph whose name starts
            // with "tongue" (case-insensitive) to zero, regardless
            // of whatever variant the exporter chose. The literal
            // `target["tongueOut"]` pins above only cover the names
            // I knew about — this catches stragglers like
            // `tongue_stick_out`, `tongueRoll`, etc., which we don't
            // animate and which were re-poking through the face on
            // certain visemes.
            for (name, i) in idx where name.lowercased().hasPrefix("tongue") {
                morpher.setWeight(0, forTargetAt: i)
            }
        }
    }
}
