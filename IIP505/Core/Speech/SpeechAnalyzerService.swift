//
//  SpeechTranscriberService.swift
//  IIP505
//
//  Created by QuangDV1 on 20/5/26.
//

#if os(iOS)
    import Foundation
    import Speech
    import AVFoundation
    import os

    @available(iOS 26.0, *)
    @MainActor
    final class SpeechAnalyzerService: STTService {
        private(set) var isRecording: Bool = false

        var isAvailable: Bool { SpeechTranscriber.isAvailable }

        nonisolated(unsafe) private var audioConverter: AVAudioConverter?
        nonisolated(unsafe) private var inputContinuation:
            AsyncStream<AnalyzerInput>.Continuation?
        nonisolated(unsafe) private var audioFileWriter: AVAudioFile?
        nonisolated(unsafe) private var recordingFileUrl: URL?

        private var audioEngine: AVAudioEngine?
        private var transcriber: SpeechTranscriber?
        private var analyzer: SpeechAnalyzer?

        func requestPermission() async -> Bool {
            let micGranted = await AVAudioApplication.requestRecordPermission()
            guard micGranted else { return false }
            return await withCheckedContinuation { cont in
                SFSpeechRecognizer.requestAuthorization {
                    cont.resume(returning: $0 == .authorized)
                }
            }
        }

        func startRecording() async throws -> AsyncStream<STTResult> {
            guard SpeechTranscriber.isAvailable else {
                AppLogger.app.error("SpeechTranscriber not available")
                throw STTError.notAvailable
            }
            let (inputStream, inputCont) = AsyncStream<AnalyzerInput>
                .makeStream()
            let (
                transcriber, analyzer, engine, converter, fileWriter, fileUrl
            ) = try await Task.detached {
                let (trans, anal, format) =
                    try await Self.setupSpeechComponents()
                try Self.setupAudioSession()
                let (eng, conv, fw, url) = try Self.setupEngine(
                    outFormat: format,
                    inputContinuation: inputCont
                )
                return (trans, anal, eng, conv, fw, url)
            }.value
            self.inputContinuation = inputCont
            self.transcriber = transcriber
            self.analyzer = analyzer
            self.audioEngine = engine
            self.audioConverter = converter
            self.audioFileWriter = fileWriter
            self.recordingFileUrl = fileUrl
            self.isRecording = true

            Task {
                do {
                    try await analyzer.start(inputSequence: inputStream)
                } catch { AppLogger.app.error("Analyzer error: \(error)") }
            }

            return extractResultStream(from: transcriber)
        }

        func stopRecording() async -> URL? {
            let engineToStop = self.audioEngine
            let savedUrl = self.recordingFileUrl
            let analyzerToStop = self.analyzer

            self.audioEngine = nil
            self.inputContinuation?.finish()
            self.inputContinuation = nil
            self.audioFileWriter = nil
            self.recordingFileUrl = nil
            self.transcriber = nil
            self.analyzer = nil
            self.isRecording = false
            await Task.detached {
                engineToStop?.inputNode.removeTap(onBus: 0)
                engineToStop?.stop()

                do {
                    try await analyzerToStop?
                        .finalizeAndFinishThroughEndOfInput()
                } catch {
                    await MainActor.run {
                        AppLogger.app.error("Finalize failed: \(error)")
                    }
                }

                try? AVAudioSession.sharedInstance().setActive(
                    false,
                    options: .notifyOthersOnDeactivation
                )
            }.value

            if let cafUrl = savedUrl {
                return await convertToM4A(from: cafUrl)
            }
            return nil
        }

        nonisolated private static func preferredLocale() async throws -> Locale
        {
            let en = Locale(identifier: "en-US")
            guard
                let resolved = await SpeechTranscriber.supportedLocale(
                    equivalentTo: en
                )
            else {
                throw STTError.notAvailable
            }
            return resolved
        }

        nonisolated private static func setupSpeechComponents() async throws
            -> (SpeechTranscriber, SpeechAnalyzer, AVAudioFormat)
        {
            let locale = try await preferredLocale()
            let transcriber = SpeechTranscriber(
                locale: locale,
                transcriptionOptions: [],
                reportingOptions: [.volatileResults],
                attributeOptions: []
            )
            let analyzer = SpeechAnalyzer(modules: [transcriber])
            guard
                let format = await SpeechAnalyzer.bestAvailableAudioFormat(
                    compatibleWith: [transcriber])
            else {
                throw STTError.notAvailable
            }
            return (transcriber, analyzer, format)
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
                throw STTError.notAvailable
            }
        }

        private func setupAudioFile(format: AVAudioFormat) throws {
            let url = FileManager.default.temporaryDirectory
                .appendingPathComponent(UUID().uuidString + ".caf")
            self.recordingFileUrl = url
            self.audioFileWriter = try AVAudioFile(
                forWriting: url,
                settings: format.settings
            )
        }

        nonisolated private static func setupEngine(
            outFormat: AVAudioFormat,
            inputContinuation: AsyncStream<AnalyzerInput>.Continuation?
        ) throws -> (AVAudioEngine, AVAudioConverter?, AVAudioFile?, URL?) {
            let engine = AVAudioEngine()
            let hwFormat = engine.inputNode.outputFormat(forBus: 0)
            guard
                let converter = AVAudioConverter(from: hwFormat, to: outFormat)
            else {
                throw STTError.notAvailable
            }

            let url = FileManager.default.temporaryDirectory
                .appendingPathComponent(UUID().uuidString + ".caf")
            let fileWriter = try? AVAudioFile(
                forWriting: url,
                settings: hwFormat.settings
            )

            let hwFmt = hwFormat
            engine.inputNode.installTap(
                onBus: 0,
                bufferSize: 4096,
                format: hwFormat
            ) { inBuf, _ in
                let frames = AVAudioFrameCount(
                    max(
                        1.0,
                        Double(inBuf.frameLength) * outFormat.sampleRate
                            / hwFmt.sampleRate
                    )
                )
                guard
                    let outBuf = AVAudioPCMBuffer(
                        pcmFormat: outFormat,
                        frameCapacity: frames
                    )
                else { return }
                var err: NSError?
                converter.convert(to: outBuf, error: &err) { _, status in
                    status.pointee = .haveData
                    return inBuf
                }
                if err == nil, outBuf.frameLength > 0 {
                    inputContinuation?.yield(AnalyzerInput(buffer: outBuf))
                    try? fileWriter?.write(from: inBuf)
                }
            }

            engine.prepare()
            do {
                try engine.start()
            } catch {
                engine.inputNode.removeTap(onBus: 0)
                inputContinuation?.finish()
                throw STTError.engineFailed(error)
            }

            return (engine, converter, fileWriter, url)
        }

        private func extractResultStream(from transcriber: SpeechTranscriber)
            -> AsyncStream<STTResult>
        {
            let (stream, cont) = AsyncStream<STTResult>.makeStream()
            Task { [weak self] in
                var accumulatedText = ""
                defer {
                    cont.finish()
                    Task { @MainActor [weak self] in self?.isRecording = false }
                }
                do {
                    for try await result in transcriber.results {
                        let text = String(result.text.characters)
                        guard !text.isEmpty else { continue }
                        let combined =
                            accumulatedText.isEmpty
                            ? text : "\(accumulatedText) \(text)"
                        cont.yield(STTResult(text: combined, isFinal: false))
                        if result.isFinal { accumulatedText = combined }
                    }
                } catch {
                    AppLogger.app.error("STT error: \(error)")
                }
            }

            return stream
        }
    }

#endif
