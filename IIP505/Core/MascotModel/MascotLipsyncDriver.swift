import Combine
import Foundation

@MainActor
final class MascotLipSyncDriver: ObservableObject {
    private struct WordTiming {
        let entries: [TimedViseme]
        let startTime: TimeInterval
    }

    unowned let controller: MascotGLBController
    private var syncTask: Task<Void, Never>?
    private var fallbackTask: Task<Void, Never>?
    private var amplitudeTask: Task<Void, Never>?

    init(controller: MascotGLBController) {
        self.controller = controller
    }

    func stopSyncing() {
        syncTask?.cancel(); syncTask = nil
        fallbackTask?.cancel(); fallbackTask = nil
        amplitudeTask?.cancel(); amplitudeTask = nil
        controller.isSpeaking = false
        controller.amplitude = 0
        var spring = VisemeSpring()
        spring.update(target: .silence, dt: 0.2)
        controller.visemeWeights = spring.current
    }

    func startSyncing(text: String, with audioPlayer: any AudioPlayer) {
        syncTask?.cancel()
        fallbackTask?.cancel()
        amplitudeTask?.cancel()

        controller.isSpeaking = true

        // 1. Listen to amplitude for dynamic jaw modulation
        amplitudeTask = Task { [weak self] in
            for await amp in audioPlayer.liveAmplitude {
                if Task.isCancelled { break }
                self?.controller.amplitude = amp
            }
        }

        // 2. Main Sync Engine: Listens for real ticks from AVAudioPlayerService
        syncTask = Task { [weak self] in
            guard let self = self else { return }
            var spring = VisemeSpring()
            var lastCurrentTime: TimeInterval = 0
            var wordTimings: [WordTiming]? = nil

            for await progress in audioPlayer.playbackProgress {
                if Task.isCancelled { break }
                
                // The moment real audio ticks arrive, cancel the self-driving fallback!
                self.fallbackTask?.cancel()

                if wordTimings == nil && progress.duration > 0 {
                    wordTimings = Self.buildSyntheticWordTimings(
                        text: text,
                        totalDur: progress.duration
                    )
                }

                guard let timings = wordTimings else { continue }

                let dt = Float(max(0.001, progress.currentTime - lastCurrentTime))
                lastCurrentTime = progress.currentTime
                let currentSec = progress.currentTime + LipSyncTuning.lookaheadSec

                let target = self.calculateTarget(timings: timings, currentSec: currentSec, duration: progress.duration)

                spring.update(target: target, dt: dt)
                self.controller.visemeWeights = spring.current
            }

            // Cleanup when real audio finishes naturally
            if !Task.isCancelled {
                self.controller.isSpeaking = false
                spring.update(target: .silence, dt: 0.2)
                self.controller.visemeWeights = spring.current
            }
        }
        
        // 3. Fallback Self-Driver
        // If the real audio player is silent (e.g. system TTS fallback), this timer takes over.
        fallbackTask = Task { [weak self] in
            guard let self = self else { return }
            
            // Wait 150ms. If real audio starts, syncTask will cancel us before we begin.
            try? await Task.sleep(nanoseconds: 150_000_000)
            if Task.isCancelled { return }
            
            print("⚠️ Real audio ticks missing. Starting self-driving lipsync fallback.")
            
            var spring = VisemeSpring()
            
            // Estimate duration: ~0.4s per word
            let wordCount = text.split(whereSeparator: { !$0.isLetter && $0 != "'" }).count
            let fallbackDuration = max(1.0, Double(wordCount) * 0.40)
            let timings = Self.buildSyntheticWordTimings(text: text, totalDur: fallbackDuration)
            
            let startTime = Date()
            var lastCurrentTime: TimeInterval = 0
            
            while !Task.isCancelled {
                let current = Date().timeIntervalSince(startTime)
                let dt = Float(max(0.001, current - lastCurrentTime))
                lastCurrentTime = current
                
                let target = self.calculateTarget(timings: timings, currentSec: current + LipSyncTuning.lookaheadSec, duration: fallbackDuration)
                
                spring.update(target: target, dt: dt)
                self.controller.visemeWeights = spring.current
                
                // Add a small 0.5s padding at the end before resting
                if current > fallbackDuration + 0.5 { break }
                try? await Task.sleep(nanoseconds: 16_666_666) // 60fps tracking
            }
            
            // Cleanup when fallback timer finishes
            if !Task.isCancelled {
                self.controller.isSpeaking = false
                spring.update(target: .silence, dt: 0.2)
                self.controller.visemeWeights = spring.current
            }
        }
    }
    
    // Helper function to extract the target viseme calculations
    private func calculateTarget(timings: [WordTiming], currentSec: TimeInterval, duration: TimeInterval) -> VisemeWeights {
        var target: VisemeWeights = .silence
        let preWordSilenceSec = LipSyncTuning.preWordSilenceSec
        
        for (i, timing) in timings.enumerated() {
            if currentSec >= timing.startTime {
                let nextTime = i + 1 < timings.count ? timings[i + 1].startTime : duration
                let wordDur = nextTime - timing.startTime
                
                guard wordDur > 0, !timing.entries.isEmpty else {
                    target = timing.entries.first.map { $0.viseme.weights + $0.coartBlend } ?? .silence
                    continue
                }
                
                if nextTime - currentSec < preWordSilenceSec, i + 1 < timings.count {
                    target = .silence
                } else {
                    let withinWord = currentSec - timing.startTime
                    let progressRatio = Float(Double(withinWord) / Double(wordDur))
                    
                    var accum: Float = 0
                    var picked = timing.entries.last!
                    for entry in timing.entries {
                        if progressRatio < accum + entry.durationFraction {
                            picked = entry
                            break
                        }
                        accum += entry.durationFraction
                    }
                    target = picked.viseme.weights + picked.coartBlend
                }
            } else {
                break
            }
        }
        return target
    }

    private static func buildSyntheticWordTimings(
        text: String,
        totalDur: Double
    ) -> [WordTiming] {
        let tokens = text.lowercased()
            .split(whereSeparator: { !$0.isLetter && $0 != "'" })
            .map(String.init)
            .filter { !$0.isEmpty }
        guard !tokens.isEmpty else { return [] }

        let perWordDur = totalDur / Double(tokens.count)
        var out: [WordTiming] = []

        for (i, word) in tokens.enumerated() {
            let entries: [TimedViseme]
            if let phonemes = CMUDictionary.phonemes(for: word) {
                entries = ARPABETPhonemes.coarticulatedVisemes(
                    forPhonemes: phonemes
                )
            } else {
                let v = Phonemizer.dominantViseme(
                    in: String(word.filter { $0.isLetter })
                )
                entries = [
                    TimedViseme(
                        viseme: v,
                        durationFraction: 1.0,
                        coartBlend: .zero
                    )
                ]
            }
            out.append(
                WordTiming(entries: entries, startTime: Double(i) * perWordDur)
            )
        }
        return out
    }
}
