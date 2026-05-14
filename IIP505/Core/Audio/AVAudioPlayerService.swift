import AVFoundation
import Foundation

@MainActor
final class AVAudioPlayerService: AudioPlayer {
    private var player: AVPlayer?
    private var currentItem: AVPlayerItem?
    private var endObserver: NSObjectProtocol?
    private var statusObservation: NSKeyValueObservation?
    private var continuation: CheckedContinuation<Void, Error>?
    private var sessionConfigured = false

    func play(_ source: AudioSource) async throws {
        stop()
        configureSessionIfNeeded()

        let url = try resolveURL(for: source)
        let item = AVPlayerItem(url: url)
        let player = AVPlayer(playerItem: item)

        self.player = player
        self.currentItem = item

        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            self.continuation = continuation

            self.endObserver = NotificationCenter.default.addObserver(
                forName: .AVPlayerItemDidPlayToEndTime,
                object: item,
                queue: .main
            ) { [weak self] _ in
                Task { @MainActor [weak self] in
                    self?.finish(with: .success(()))
                }
            }

            self.statusObservation = item.observe(\.status, options: [.new]) { [weak self] item, _ in
                if item.status == .failed {
                    let error = item.error ?? NSError(domain: "AVPlayerItem", code: -1)
                    Task { @MainActor [weak self] in
                        self?.finish(with: .failure(AudioPlayerError.itemFailed(error)))
                    }
                }
            }

            player.play()
        }
    }

    func stop() {
        player?.pause()
        if continuation != nil {
            finish(with: .failure(AudioPlayerError.cancelled))
        } else {
            cleanup()
        }
    }

    private func finish(with result: Result<Void, Error>) {
        guard let continuation else {
            cleanup()
            return
        }
        self.continuation = nil
        cleanup()
        switch result {
        case .success: continuation.resume()
        case .failure(let error): continuation.resume(throwing: error)
        }
    }

    private func cleanup() {
        if let endObserver {
            NotificationCenter.default.removeObserver(endObserver)
        }
        endObserver = nil
        statusObservation?.invalidate()
        statusObservation = nil
        currentItem = nil
        player = nil
    }

    private func resolveURL(for source: AudioSource) throws -> URL {
        switch source {
        case .remote(let url):
            return url
        case .bundle(let name, let ext):
            guard let url = Bundle.main.url(forResource: name, withExtension: ext) else {
                throw AudioPlayerError.invalidBundleResource(name: name, ext: ext)
            }
            return url
        }
    }

    private func configureSessionIfNeeded() {
        guard !sessionConfigured else { return }
        sessionConfigured = true
        #if os(iOS)
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
        try? AVAudioSession.sharedInstance().setActive(true)
        #endif
    }
}
