import Foundation

/// In-memory loader for the CMU Pronouncing Dictionary (`cmudict.dict` in
/// our resources, sourced from https://github.com/cmusphinx/cmudict).
/// 134k words mapped to ARPABET phoneme sequences with stress digits.
///
/// Loaded lazily on first lookup. Parse takes ~250 ms on iPhone hardware
/// for the full file; subsequent lookups are O(1) dictionary hits. Memory
/// footprint is ~6 MB for the parsed map — acceptable for an app of this
/// scale and far simpler than embedding a neural G2P.
enum CMUDictionary {
    /// Look up the dominant viseme for a word — single-shape fallback path.
    static func dominantViseme(for word: String) -> Viseme? {
        let key = word.lowercased()
        guard let phonemes = lookup[key] else { return nil }
        return ARPABETPhonemes.dominantViseme(forPhonemes: phonemes)
    }

    /// Look up the full CMU phoneme sequence for a word (e.g. "hello" →
    /// `["HH", "AH0", "L", "OW1"]`). Returns `nil` for OOV words.
    static func phonemes(for word: String) -> [String]? {
        return lookup[word.lowercased()]
    }

    /// Lazy-loaded word → [phoneme] map. Synchronous on first access.
    private static let lookup: [String: [String]] = {
        let start = Date()
        guard let url = Bundle.main.url(forResource: "cmudict", withExtension: "txt"),
              let data = try? Data(contentsOf: url),
              let text = String(data: data, encoding: .utf8) else {
            NSLog("CMUDICT load failed — file not in bundle?")
            return [:]
        }

        var map: [String: [String]] = [:]
        map.reserveCapacity(140_000)

        // Each line: `word PH1 PH2 PH3` (whitespace-separated). Variants
        // appear as `word(2) PH1 ...` — we drop the `(N)` and only keep the
        // first pronunciation we see, which is the most common one.
        for raw in text.split(separator: "\n", omittingEmptySubsequences: true) {
            // CMU dict uses `;;;` for comment lines.
            if raw.hasPrefix(";;;") { continue }
            let parts = raw.split(whereSeparator: { $0 == " " || $0 == "\t" })
            guard parts.count >= 2 else { continue }
            var word = String(parts[0])
            // Drop variant suffix `(2)`, `(3)`, etc.
            if let parenIdx = word.firstIndex(of: "(") {
                word = String(word[..<parenIdx])
            }
            if map[word] != nil { continue }
            let phonemes = parts.dropFirst().map { String($0) }
            map[word] = phonemes
        }

        let ms = Int(Date().timeIntervalSince(start) * 1000)
        NSLog("CMUDICT loaded %d words in %d ms", map.count, ms)
        return map
    }()
}
