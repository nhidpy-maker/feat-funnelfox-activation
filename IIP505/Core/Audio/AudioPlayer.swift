import Foundation

@MainActor
public protocol AudioPlayer: AnyObject {
    var playbackProgress:
        AsyncStream<(currentTime: TimeInterval, duration: TimeInterval)>
    { get }
    var liveAmplitude: AsyncStream<Float> { get }
    func play(_ source: AudioSource) async throws
    func stop()
}

public enum AudioPlayerError: Error {
    case invalidBundleResource(name: String, ext: String)
    case itemFailed(Error)
    case cancelled
}
