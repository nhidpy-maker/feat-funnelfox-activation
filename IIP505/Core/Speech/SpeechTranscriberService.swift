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
        var isAvailable: Bool { true }

        nonisolated(unsafe) private var audioConverter: AVAudioConverter?
        nonisolated(unsafe) private var inputContinuation:
            AsyncStream<AnalyzerInput>.Continuation?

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
            let session = AVAudioSession.sharedInstance()
            do {
                try session.setCategory(
                    .playAndRecord,
                    mode: .spokenAudio,
                    options: [.defaultToSpeaker, .allowBluetoothHFP]
                )
                try session.setActive(
                    true,
                    options: .notifyOthersOnDeactivation
                )
            } catch { throw STTError.audiSessionFailed(error) }

            let locale = await preferredLocale()
            let newTranscriber = SpeechTranscriber(
                locale: <#T##Locale#>,
                transcriptionOptions: [],
                reportingOptions: [.volatileResults],
                attributeOptions: [],
            )
            let newAnalyzer = SpeechAnalyzer(modules: [newTranscriber])
            guard
                let preferredFormat =
                    await SpeechAnalyzer.bestAvailableAudioFormat(
                        compatibleWith: [newTranscriber])
            else { throw STTError.notAvailable }

            let engine = AVAudioEngine()
            let hwFormat = engine.inputNode.outputFormat(forBus: 0)
            guard
                let converter = AVAudioConverter(
                    from: hwFormat,
                    to: preferredFormat
                )
            else { throw STTError.notAvailable }

            let (inputStream, inputCont) = AsyncStream<AnalyzerInput>
                .makeStream()
            self.audioConverter = converter
            self.inputContinuation = inputCont

            let hwFmt = hwFormat
            let outFmt = preferredFormat
            engine.inputNode.installTap(
                onBus: 0,
                bufferSize: 4096,
                format: hwFormat
            ) { [weak self] inBuf, _ in
                guard let self else { return }
                let frames = AVAudioFrameCount(
                    max(
                        1.0,
                        Double(inBuf.frameLength) * outFmt.sampleRate
                            / hwFmt.sampleRate
                    )
                )
                guard
                    let outBuf = AVAudioPCMBuffer(
                        pcmFormat: outFmt,
                        frameCapacity: frames
                    )
                else { return }
                var err: NSError?
                self.audioConverter?.convert(to: outBuf, error: &err) {
                    _,
                    status in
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

            try await newAnalyzer.start(inputSequence: inputStream)
            self.audioEngine = engine
            self.transcriber = newTranscriber
            self.analyzer = newAnalyzer
            isRecording = true

            let (resultStream, resultCont) = AsyncStream<STTResult>.makeStream()
            Task { [weak self] in
                defer {
                    resultCont.finish()
                    Task { @MainActor [weak self] in self?.isRecording = false }
                }
                do {
                    for try await result in newTranscriber.results {
                        let text = String(result.text.characters)
                        guard !text.isEmpty else { continue }
                        resultCont.yield(
                            STTResult(text: text, isFinal: result.isFinal)
                        )
                    }
                } catch { AppLogger.app.error("STT error: \(error)") }
            }

            return resultStream
        }

        func stopRecording() async {
            audioEngine?.inputNode.removeTap(onBus: 0)
            audioEngine?.stop()
            audioEngine = nil
            inputContinuation?.finish()
            inputContinuation = nil
            
            await analyzer?.finalizeAndFinishThroughEndOfInput()
            transcriber = nil; analyzer = nil; isRecording = false
            try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        }

        private func preferredLocale() async -> Locale {
            let supportedLocales = await SpeechTranscriber.supportedLocales
            if supportedLocales.contains(Locale.current) {
                return Locale.current
            }
            let en = Locale(identifier: "en-US")
            return supportedLocales.contains(en)
                ? en : (supportedLocales.first ?? en)
        }
    }

#endif
