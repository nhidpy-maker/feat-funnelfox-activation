#if os(iOS)
    import Foundation
    import Speech
    import AVFoundation
    import os

    @MainActor
    final class SFSpeechRecognizerService: STTService {
        private(set) var isAvailable: Bool = false
        private(set) var isRecording: Bool = false

        private var recognizer: SFSpeechRecognizer?
        private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
        private var recognitionTask: SFSpeechRecognitionTask?
        private var audioEngine: AVAudioEngine?

        nonisolated(unsafe) private var audioFileWriter: AVAudioFile?
        nonisolated(unsafe) private var recordingFileURL: URL?

        func requestPermission() async -> Bool {
            let micGranted = await AVAudioApplication.requestRecordPermission()
            guard micGranted else { return false }

            let speechGranted = await withCheckedContinuation { cont in
                SFSpeechRecognizer.requestAuthorization {
                    cont.resume(returning: $0 == .authorized)
                }
            }
            guard speechGranted else { return false }

            let rec = SFSpeechRecognizer(locale: Locale(identifier: "en-US"))
            recognizer = rec
            isAvailable = rec?.isAvailable ?? false
            return isAvailable
        }

        func startRecording() async throws -> AsyncStream<STTResult> {
            guard let recognizer, recognizer.isAvailable else {
                throw STTError.notAvailable
            }

            // Offload the heavy AVFoundation setup to a background thread
            let (request, engine, fileUrl, fileWriter) = try await Task.detached
            {
                try Self.setupAudioSession()
                let request = Self.setupRecognitionRequest()
                let (engine, fileUrl, fileWriter) = try Self.setupEngine(
                    request: request
                )

                return (request, engine, fileUrl, fileWriter)
            }.value

            // Update state on the Main Actor
            self.audioEngine = engine
            self.recognitionRequest = request
            self.recordingFileURL = fileUrl
            self.audioFileWriter = fileWriter
            self.isRecording = true

            return extractResultStream(recognizer: recognizer, request: request)
        }

        func stopRecording() async -> URL? {
            audioEngine?.inputNode.removeTap(onBus: 0)
            audioEngine?.stop()
            audioEngine = nil

            recognitionRequest?.endAudio()
            recognitionRequest = nil
            recognitionTask?.finish()
            recognitionTask = nil

            audioFileWriter = nil
            let savedURL = recordingFileURL
            recordingFileURL = nil

            try? AVAudioSession.sharedInstance().setActive(
                false,
                options: .notifyOthersOnDeactivation
            )
            isRecording = false

            if let cafUrl = savedURL {
                return await convertToM4A(from: cafUrl)
            }
            return nil
        }

        nonisolated private static func setupAudioSession() throws {
            let session = AVAudioSession.sharedInstance()
            do {
                try session.setCategory(
                    .playAndRecord,
                    mode: .spokenAudio,
                    options: [.defaultToSpeaker, .allowBluetoothHFP]
                )
                try session.setActive(true)
            } catch {
                throw STTError.audioSessionFailed(error)
            }
        }

        nonisolated private static func setupRecognitionRequest()
            -> SFSpeechAudioBufferRecognitionRequest
        {
            let request = SFSpeechAudioBufferRecognitionRequest()
            request.shouldReportPartialResults = true
            request.requiresOnDeviceRecognition = false
            return request
        }

        nonisolated private static func setupEngine(
            request: SFSpeechAudioBufferRecognitionRequest
        ) throws -> (AVAudioEngine, URL, AVAudioFile?) {
            let engine = AVAudioEngine()
            let hwFormat = engine.inputNode.outputFormat(forBus: 0)

            let fileUrl = FileManager.default.temporaryDirectory
                .appendingPathComponent(UUID().uuidString + ".caf")
            let audioFileWriter = try? AVAudioFile(
                forWriting: fileUrl,
                settings: hwFormat.settings
            )

            engine.inputNode.installTap(
                onBus: 0,
                bufferSize: 4096,
                format: hwFormat
            ) { buffer, _ in
                request.append(buffer)
                try? audioFileWriter?.write(from: buffer)
            }

            engine.prepare()
            do {
                try engine.start()
            } catch {
                engine.inputNode.removeTap(onBus: 0)
                throw STTError.engineFailed(error)
            }

            return (engine, fileUrl, audioFileWriter)
        }

        private func extractResultStream(
            recognizer: SFSpeechRecognizer,
            request: SFSpeechAudioBufferRecognitionRequest,
        ) -> AsyncStream<STTResult> {
            let (stream, cont) = AsyncStream<STTResult>.makeStream()
            let task = recognizer.recognitionTask(with: request) {
                [weak self] result, error in
                if let result {
                    cont.yield(
                        STTResult(
                            text: result.bestTranscription.formattedString,
                            isFinal: result.isFinal
                        )
                    )
                    if result.isFinal { cont.finish() }
                }
                if let error {
                    let nsError = error as NSError
                    let isCancelled =
                        nsError.domain == "kAFAssistantErrorDomain"
                        && nsError.code == 1110

                    if !isCancelled {
                        AppLogger.app.error(
                            "SFSpeechRecognizer error: \(error)"
                        )
                    }
                    cont.finish()
                    Task { @MainActor [weak self] in
                        self?.isRecording = false
                    }
                }
            }

            self.recognitionTask = task

            return stream
        }
    }
#endif
