import Foundation

@MainActor
public protocol AudioPlayer: AnyObject {
    func play(_ source: AudioSource) async throws
    func stop()
}

public enum AudioPlayerError: Error {
    case invalidBundleResource(name: String, ext: String)
    case itemFailed(Error)
    case cancelled
}
