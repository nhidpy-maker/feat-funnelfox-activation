import Foundation

@MainActor
final class SilentAudioPlayer: AudioPlayer {
    var playbackProgress:
        AsyncStream<(currentTime: TimeInterval, duration: TimeInterval)>
    {
        AsyncStream { _ in }
    }

    var liveAmplitude: AsyncStream<Float> {
        AsyncStream { _ in }
    }

    func play(_ source: AudioSource) async throws {}
    func stop() {}
}
