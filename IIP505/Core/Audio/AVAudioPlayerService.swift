import AVFoundation
import Combine
import Foundation

@MainActor
final class AVAudioPlayerService: AudioPlayer {
    private let engine = AVAudioEngine()
    private var playerNode = AVAudioPlayerNode()

    // Combine Subjects act as an indestructible event bus for the Singleton
    private let progressSubject = PassthroughSubject<
        (currentTime: TimeInterval, duration: TimeInterval), Never
    >()
    private let amplitudeSubject = PassthroughSubject<Float, Never>()

    // Wraps the Combine subject in a fresh AsyncStream EVERY TIME the View is recreated.
    // This perfectly solves the navigation bug where returning to the screen breaks the stream!
    public var playbackProgress:
        AsyncStream<(currentTime: TimeInterval, duration: TimeInterval)>
    {
        AsyncStream { continuation in
            var cancellable: AnyCancellable?
            cancellable = progressSubject.sink { value in
                continuation.yield(value)
            }
            continuation.onTermination = { @Sendable _ in
                cancellable?.cancel()
            }
        }
    }

    public var liveAmplitude: AsyncStream<Float> {
        AsyncStream { continuation in
            var cancellable: AnyCancellable?
            cancellable = amplitudeSubject.sink { value in
                continuation.yield(value)
            }
            continuation.onTermination = { @Sendable _ in
                cancellable?.cancel()
            }
        }
    }

    private var syncTask: Task<Void, Never>?
    private var currentPlayTask: Task<Void, Error>?
    private var ttsRenderer: TTSFileRenderer?

    init() {
        engine.attach(playerNode)
        engine.connect(playerNode, to: engine.mainMixerNode, format: nil)

        let format = engine.mainMixerNode.outputFormat(forBus: 0)
        engine.mainMixerNode.installTap(
            onBus: 0,
            bufferSize: 1024,
            format: format
        ) { [weak self] buffer, _ in
            let amp = Self.rms(of: buffer) * 3.5
            self?.amplitudeSubject.send(min(1.0, amp))
        }
    }

    func play(_ source: AudioSource) async throws {
        stop()
        try configureSessionIfNeeded()

        currentPlayTask = Task {
            let url = try await resolveURL(for: source)
            let file = try AVAudioFile(forReading: url)

            engine.detach(playerNode)
            playerNode = AVAudioPlayerNode()
            engine.attach(playerNode)
            engine.connect(playerNode, to: engine.mainMixerNode, format: nil)
            
            if !engine.isRunning {
                try engine.start()
            }
            try Task.checkCancellation()

            let duration =
                TimeInterval(file.length) / file.processingFormat.sampleRate

            await withCheckedContinuation { continuation in
                playerNode.scheduleFile(file, at: nil) {
                    Task { @MainActor in continuation.resume() }
                }
                playerNode.play()
                startSyncTask(duration: duration)
            }
        }
        try await currentPlayTask?.value
    }

    func stop() {
        currentPlayTask?.cancel()
        currentPlayTask = nil
        syncTask?.cancel()
        syncTask = nil
        if playerNode.isPlaying {
            playerNode.pause()
        }
        engine.pause()
        
        amplitudeSubject.send(0)
    }

    private func startSyncTask(duration: TimeInterval) {
        syncTask?.cancel()
        syncTask = Task {
            let startTime = Date()
            while !Task.isCancelled {
                let current = Date().timeIntervalSince(startTime)
                progressSubject.send((currentTime: current, duration: duration))

                if current > duration + 0.5 { break }
                try? await Task.sleep(nanoseconds: 16_666_666)  // 60fps tracking
            }
        }
    }

    private func resolveURL(for source: AudioSource) async throws -> URL {
        switch source {
        case .bundle(let name, let ext):
            guard
                let url = Bundle.main.url(forResource: name, withExtension: ext)
            else {
                throw NSError(domain: "AudioPlayer", code: -1)
            }
            return url
        case .remote(let url):
            let (localURL, _) = try await URLSession.shared.download(from: url)
            let tempURL = FileManager.default.temporaryDirectory
                .appendingPathComponent(url.lastPathComponent)
            if FileManager.default.fileExists(atPath: tempURL.path) {
                try FileManager.default.removeItem(at: tempURL)
            }
            try FileManager.default.moveItem(at: localURL, to: tempURL)
            return tempURL
        case .tts(let text):
            let tempURL = FileManager.default.temporaryDirectory
                .appendingPathComponent(UUID().uuidString + ".caf")
            let renderer = TTSFileRenderer(url: tempURL)
            self.ttsRenderer = renderer  // Retain renderer while working
            return try await renderer.render(text: text)
        }
    }

    private func configureSessionIfNeeded() throws {
        try AVAudioSession.sharedInstance().setCategory(
            .playback,
            mode: .default
        )
        try AVAudioSession.sharedInstance().setActive(true)
    }

    private static func rms(of buffer: AVAudioPCMBuffer) -> Float {
        guard let data = buffer.floatChannelData, buffer.frameLength > 0 else {
            return 0
        }
        let n = Int(buffer.frameLength)
        let ch = data[0]
        var sumSq: Float = 0
        for i in 0..<n { sumSq += ch[i] * ch[i] }
        return (sumSq / Float(n)).squareRoot()
    }
}

// Helper class to render Apple TTS to an audio file
final class TTSFileRenderer: NSObject, AVSpeechSynthesizerDelegate {
    private let synthesizer = AVSpeechSynthesizer()
    private var continuation: CheckedContinuation<URL, Error>?
    private var audioFile: AVAudioFile?
    private let url: URL

    init(url: URL) {
        self.url = url
        super.init()
        synthesizer.delegate = self
    }

    func render(text: String) async throws -> URL {
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = await MainActor.run { AVSpeechSynthesisVoice.setVoice() }
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate

        return try await withCheckedThrowingContinuation { cont in
            self.continuation = cont
            synthesizer.write(utterance) { [weak self] buffer in
                guard let self = self, let pcm = buffer as? AVAudioPCMBuffer
                else { return }
                do {
                    if self.audioFile == nil {
                        self.audioFile = try AVAudioFile(
                            forWriting: self.url,
                            settings: pcm.format.settings
                        )
                    }
                    try self.audioFile?.write(from: pcm)
                } catch {
                    self.synthesizer.stopSpeaking(at: .immediate)
                    self.continuation?.resume(throwing: error)
                    self.continuation = nil
                }
            }
        }
    }

    func speechSynthesizer(
        _ synthesizer: AVSpeechSynthesizer,
        didFinish utterance: AVSpeechUtterance
    ) {
        continuation?.resume(returning: url)
        continuation = nil
    }

    func speechSynthesizer(
        _ synthesizer: AVSpeechSynthesizer,
        didCancel utterance: AVSpeechUtterance
    ) {
        continuation?.resume(throwing: NSError(domain: "TTS", code: -1))
        continuation = nil
    }
}
