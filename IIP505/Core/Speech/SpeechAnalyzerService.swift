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
        nonisolated(unsafe) private var inputContinuation:AsyncStream<AnalyzerInput>.Continuation?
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
                AppLogger.app.error(
                    "SpeechTranscriberService: SpeechTranscriber not available on this device"
                )
                throw STTError.notAvailable
            }

            let (transcriber, analyzer, preferredFormat) = try await setupSpeechComponents()
            try setupAudioSession()
            
            let (inputStream, inputCont) = AsyncStream<AnalyzerInput>.makeStream()
            self.inputContinuation = inputCont
            
            let engine = try setupEngine(outFormat: preferredFormat)
            self.audioEngine = engine
            self.transcriber = transcriber
            self.analyzer = analyzer
            isRecording = true
            
            Task {
                do { try await analyzer.start(inputSequence: inputStream) }
                catch {
                    AppLogger.app.error("Analyzer error: \(error)")
                }
            }
            
            return extractResultStream(from: transcriber)
        }

        func stopRecording() async -> URL? {
            audioEngine?.inputNode.removeTap(onBus: 0)
            audioEngine?.stop()
            audioEngine = nil

            inputContinuation?.finish()
            inputContinuation = nil

            audioFileWriter = nil
            let savedUrl = recordingFileUrl
            recordingFileUrl = nil

            do {
                try await analyzer?.finalizeAndFinishThroughEndOfInput()
            } catch {
                AppLogger.app.error("Finalize failed: \(error)")
            }
            transcriber = nil
            analyzer = nil

            try? AVAudioSession.sharedInstance().setActive(
                false,
                options: .notifyOthersOnDeactivation
            )
            isRecording = false
            
            if let cafUrl = savedUrl {
                return await convertToM4A(from: cafUrl)
            }
            return nil
        }

        private func preferredLocale() async throws -> Locale {
            let en = Locale(identifier: "en-US")
            guard
                let resolved = await SpeechTranscriber.supportedLocale(
                    equivalentTo: en
                )
            else {
                AppLogger.app.error(
                    "SpeechTranscriberService: en-US not in supportedLocales"
                )
                throw STTError.notAvailable
            }
            return resolved
        }

        private func setupSpeechComponents() async throws -> (
            SpeechTranscriber, SpeechAnalyzer, AVAudioFormat
        ) {
            let locale = try await preferredLocale()
            let transcriber = SpeechTranscriber(
                locale: locale,
                transcriptionOptions: [],
                reportingOptions: [.volatileResults],
                attributeOptions: [],
            )
            let analyzer = SpeechAnalyzer(modules: [transcriber])
            guard
                let format = await SpeechAnalyzer.bestAvailableAudioFormat(
                    compatibleWith: [transcriber])
            else {
                AppLogger.app.error(
                    "SpeechTranscriberService: no audio format available for \(locale.identifier)"
                )
                throw STTError.notAvailable
            }
            return (transcriber, analyzer, format)
        }

        private func setupAudioSession() throws {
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
            let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".caf")
            self.recordingFileUrl = url
            self.audioFileWriter = try AVAudioFile(forWriting: url, settings: format.settings)
        }
        
        private func setupEngine(outFormat: AVAudioFormat) throws -> AVAudioEngine {
            let engine = AVAudioEngine()
            let hwFormat = engine.inputNode.outputFormat(forBus: 0)
            guard let converter = AVAudioConverter(from: hwFormat, to: outFormat) else {
                throw STTError.notAvailable
            }
            self.audioConverter = converter
            
            try setupAudioFile(format: hwFormat)
            
            let hwFmt = hwFormat
            engine.inputNode.installTap(onBus: 0, bufferSize: 4096, format: hwFormat) { [weak self] inBuf, _ in
                guard let self else { return }
                let frames = AVAudioFrameCount(max(1.0, Double(inBuf.frameLength) * outFormat.sampleRate / hwFmt.sampleRate))
                guard let outBuf = AVAudioPCMBuffer(pcmFormat: outFormat, frameCapacity: frames) else { return }
                var err: NSError?
                self.audioConverter?.convert(to: outBuf, error: &err) { _, status in
                    status.pointee = .haveData
                    return inBuf
                }
                if err == nil, outBuf.frameLength > 0 {
                    self.inputContinuation?.yield(AnalyzerInput(buffer: outBuf))
                    try? self.audioFileWriter?.write(from: inBuf)
                }
            }
            
            engine.prepare()
            do {
                try engine.start()
            } catch {
                engine.inputNode.removeTap(onBus: 0)
                self.inputContinuation?.finish()
                throw STTError.engineFailed(error)
            }
            
            return engine
        }
        
        private func extractResultStream(from transcriber: SpeechTranscriber) -> AsyncStream<STTResult> {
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
                        let combined = accumulatedText.isEmpty ? text : "\(accumulatedText) \(text)"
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
