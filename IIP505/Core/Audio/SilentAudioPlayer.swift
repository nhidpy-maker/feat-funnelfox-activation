import Foundation

@MainActor
final class SilentAudioPlayer: AudioPlayer {
    func play(_ source: AudioSource) async throws {}
    func stop() {}
}
