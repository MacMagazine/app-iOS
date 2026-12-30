import UIKit

/// Brightness of the part of an artwork that sits behind a control drawn on top of it.
enum ArtworkTone {
    /// Average luma, from 0 (black) to 1 (white), below which a dark icon practically disappears.
    /// Kept low on purpose: the default glass is preferred while the icon can still be seen.
    static let darkThreshold: CGFloat = 0.08

    private static let sampleSide = 8

    @concurrent
    static func isDark(_ image: UIImage, behind control: CGRect, in cardSize: CGSize) async -> Bool {
        guard let luma = luma(of: image, behind: control, in: cardSize) else { return false }
        return luma < darkThreshold
    }

    /// Maps a rectangle of the card to the pixels of an artwork that fills the card, centered.
    static func sampleRect(for control: CGRect, in cardSize: CGSize, imageSize: CGSize) -> CGRect? {
        guard cardSize.width > 0, cardSize.height > 0, imageSize.width > 0, imageSize.height > 0 else { return nil }

        let scale = max(cardSize.width / imageSize.width, cardSize.height / imageSize.height)
        let hiddenWidth = (imageSize.width * scale - cardSize.width) / 2
        let hiddenHeight = (imageSize.height * scale - cardSize.height) / 2
        let rect = CGRect(
            x: (control.minX + hiddenWidth) / scale,
            y: (control.minY + hiddenHeight) / scale,
            width: control.width / scale,
            height: control.height / scale
        )
        .intersection(CGRect(origin: .zero, size: imageSize))

        return rect.isEmpty ? nil : rect
    }

    static func luma(of image: UIImage, behind control: CGRect, in cardSize: CGSize) -> CGFloat? {
        guard let cgImage = image.cgImage,
              let rect = sampleRect(
                for: control,
                in: cardSize,
                imageSize: CGSize(width: cgImage.width, height: cgImage.height)
              ),
              let sample = cgImage.cropping(to: rect) else { return nil }

        var pixels = [UInt8](repeating: .max, count: sampleSide * sampleSide)
        let hasDrawn = pixels.withUnsafeMutableBytes { buffer in
            guard let context = CGContext(
                data: buffer.baseAddress,
                width: sampleSide,
                height: sampleSide,
                bitsPerComponent: 8,
                bytesPerRow: sampleSide,
                space: CGColorSpaceCreateDeviceGray(),
                bitmapInfo: CGImageAlphaInfo.none.rawValue
            ) else { return false }

            context.interpolationQuality = .medium
            context.draw(sample, in: CGRect(x: 0, y: 0, width: sampleSide, height: sampleSide))
            return true
        }
        guard hasDrawn else { return nil }

        let total = pixels.reduce(0) { $0 + Int($1) }
        return CGFloat(total) / CGFloat(pixels.count * Int(UInt8.max))
    }
}
