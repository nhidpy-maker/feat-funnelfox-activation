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
    final class SpeechTranscriberService: STTService {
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
                AppLogger.app.error("SpeechTranscriberService: SpeechTranscriber not available on this device")
                throw STTError.notAvailable
            }
            
            let locale = try await preferredLocale()
            let newTranscriber = SpeechTranscriber(
                locale: locale,
                transcriptionOptions: [],
                reportingOptions: [.volatileResults],
                attributeOptions: []
            )
            let newAnalyzer = SpeechAnalyzer(modules: [newTranscriber])
            guard let preferredFormat = await SpeechAnalyzer.bestAvailableAudioFormat(
                compatibleWith: [newTranscriber])
            else {
                AppLogger.app.error("SpeechTranscriberService: no audio format available for \(locale.identifier)")
                throw STTError.notAvailable
            }
            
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

            let engine = AVAudioEngine()
            let hwFormat = engine.inputNode.outputFormat(forBus: 0)
            guard let converter = AVAudioConverter(from: hwFormat, to: preferredFormat)
            else { throw STTError.notAvailable }

            let (inputStream, inputCont) = AsyncStream<AnalyzerInput>.makeStream()
            self.audioConverter = converter
            self.inputContinuation = inputCont

            let hwFmt = hwFormat
            let outFmt = preferredFormat
            engine.inputNode.installTap(onBus: 0, bufferSize: 4096, format: hwFormat) {
                [weak self] inBuf, _ in
                guard let self else { return }
                let frames = AVAudioFrameCount(
                    max(1.0, Double(inBuf.frameLength) * outFmt.sampleRate / hwFmt.sampleRate)
                )
                guard let outBuf = AVAudioPCMBuffer(pcmFormat: outFmt, frameCapacity: frames)
                else { return }
                var err: NSError?
                self.audioConverter?.convert(to: outBuf, error: &err) { _, status in
                    status.pointee = .haveData
                    return inBuf
                }
                if err == nil, outBuf.frameLength > 0 {
                    self.inputContinuation?.yield(AnalyzerInput(buffer: outBuf))
                }
            }

            engine.prepare()
            do { try engine.start() } catch {
                engine.inputNode.removeTap(onBus: 0)
                inputCont.finish()
                throw STTError.engineFailed(error)
            }

            self.audioEngine = engine
            self.transcriber = newTranscriber
            self.analyzer = newAnalyzer
            isRecording = true

            Task {
                do { try await newAnalyzer.start(inputSequence: inputStream) }
                catch { AppLogger.app.error("Analyzer error: \(error)") }
            }

            let (resultStream, resultCont) = AsyncStream<STTResult>.makeStream()
            Task { [weak self] in
                var accumulatedText = ""
                defer {
                    resultCont.finish()
                    Task { @MainActor [weak self] in self?.isRecording = false }
                }
                do {
                    for try await result in newTranscriber.results {
                        let text = String(result.text.characters)
                        guard !text.isEmpty else { continue }
                        
                        let combinedText = accumulatedText.isEmpty ? text : accumulatedText + " " + text
                        
                        // SFSpeechRecognizer only sends isFinal=true at the very end of the entire session.
                        // SpeechTranscriber sends isFinal=true at the end of each sentence/segment.
                        // We yield false here so the ViewModel doesn't think the whole session ended early.
                        resultCont.yield(STTResult(text: combinedText, isFinal: false))
                        
                        if result.isFinal {
                            accumulatedText = combinedText
                        }
                    }
                } catch { AppLogger.app.error("STT result error: \(error)") }
            }

            return resultStream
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

            return savedUrl
        }

        private func preferredLocale() async throws -> Locale {
            let en = Locale(identifier: "en-US")
            guard let resolved = await SpeechTranscriber.supportedLocale(equivalentTo: en) else {
                AppLogger.app.error("SpeechTranscriberService: en-US not in supportedLocales")
                throw STTError.notAvailable
            }
            return resolved
        }
    }

#endif
