import UIKit

/// Sample an image's average colour and return a UIColor.
///
/// Mirrors the web app's `useImageAmbientColor` algorithm:
///   - downscale to 16×16 to average broadly
///   - average non-transparent pixels
///   - lift very dark averages toward a 0.35 luminance floor so the
///     rim doesn't go pitch-black under a dim backdrop
///
/// Used to colour the mascot's rim light from the lesson backdrop
/// image, so the silhouette glow matches the scene's hue.
enum AmbientImageColor {

    /// Async — load `url`, downsample, return the average colour.
    /// Returns `nil` on any failure (network, decode, etc.); caller
    /// should keep its existing colour in that case.
    static func sampleAsync(url: URL) async -> UIColor? {
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            guard let img = UIImage(data: data) else { return nil }
            return averageColor(img)
        } catch {
            return nil
        }
    }

    private static func averageColor(_ img: UIImage) -> UIColor? {
        guard let cg = img.cgImage else { return nil }
        let size = 16
        let cs = CGColorSpaceCreateDeviceRGB()
        let bytesPerRow = size * 4
        var data = [UInt8](repeating: 0, count: bytesPerRow * size)
        let bitmapInfo = CGImageAlphaInfo.premultipliedLast.rawValue
        guard let ctx = CGContext(data: &data,
                                  width: size, height: size,
                                  bitsPerComponent: 8,
                                  bytesPerRow: bytesPerRow,
                                  space: cs,
                                  bitmapInfo: bitmapInfo) else {
            return nil
        }
        ctx.draw(cg, in: CGRect(x: 0, y: 0, width: size, height: size))

        var rSum = 0, gSum = 0, bSum = 0, count = 0
        for i in stride(from: 0, to: data.count, by: 4) {
            // Ignore mostly-transparent pixels.
            if data[i + 3] < 8 { continue }
            rSum += Int(data[i])
            gSum += Int(data[i + 1])
            bSum += Int(data[i + 2])
            count += 1
        }
        guard count > 0 else { return nil }
        var r = Float(rSum) / Float(count) / 255
        var g = Float(gSum) / Float(count) / 255
        var b = Float(bSum) / Float(count) / 255

        // Lift dark averages (luminance < 0.35) so the rim still
        // reads against a dim backdrop. Preserves hue, only boosts
        // brightness.
        let lum = 0.2126 * r + 0.7152 * g + 0.0722 * b
        if lum < 0.35 {
            let k = 0.35 / max(lum, 0.05)
            r = min(r * k, 1)
            g = min(g * k, 1)
            b = min(b * k, 1)
        }
        return UIColor(red: CGFloat(r), green: CGFloat(g),
                       blue: CGFloat(b), alpha: 1)
    }
}
