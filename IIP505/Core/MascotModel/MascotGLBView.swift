import SwiftUI
import SceneKit
import GLTFKit2

/// SwiftUI view that renders the **same** `mascot_arkit8.glb` the web app
/// (english.phungtrung.com) uses, via GLTFKit2 → SceneKit.
///
/// RealityKit's USD loader consolidated the multi-mesh Arkit8 blendshape
/// sets into one component exposing only one mesh's mapping, so lipsync
/// couldn't be driven. SceneKit's `SCNMorpher` lives per-geometry, the
/// same pattern Three.js uses on the web — that's what unlocks lipsync
/// on iOS without re-authoring the asset.
///
/// Animation layers, in `MascotGLBController`:
///   * Arm rest pose (web's `aimUpperarmDown` / `aimForearmDown`).
///   * Idle: Spine02 breathing, Pelvis weight-shift, Waist sway, Foot fidget.
///   * Lipsync: per-frame morpher writes from VoiceManager's viseme recipe.
///   * Emotion holds + one-shot gestures.
struct MascotGLBView: UIViewRepresentable {

    @ObservedObject var controller: MascotGLBController

    func makeUIView(context: Context) -> SCNView {
        let scnView = SCNView(frame: .zero)
        scnView.backgroundColor = .clear
        scnView.allowsCameraControl = false
        scnView.autoenablesDefaultLighting = false
        scnView.antialiasingMode = .multisampling4X
        scnView.rendersContinuously = true
        // Coordinator owns the SCNSceneRendererDelegate so we get a
        // per-frame tick on the main queue — that's where lipsync and
        // procedural-idle updates land.
        scnView.delegate = controller
        controller.attach(scnView: scnView)
        return scnView
    }

    func updateUIView(_ uiView: SCNView, context: Context) {}
}
