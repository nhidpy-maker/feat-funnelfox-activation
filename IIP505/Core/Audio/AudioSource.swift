import Foundation

public enum AudioSource: Sendable, Equatable {
    case remote(URL)
    case bundle(name: String, ext: String)
    case tts(String)

    public static func from(string: String, bundleExtension: String = "mp3") -> AudioSource? {
        if let url = URL(string: string), let scheme = url.scheme?.lowercased(),
           scheme == "http" || scheme == "https" {
            return .remote(url)
        }
        guard !string.isEmpty else { return nil }
        return .bundle(name: string, ext: bundleExtension)
    }
}
