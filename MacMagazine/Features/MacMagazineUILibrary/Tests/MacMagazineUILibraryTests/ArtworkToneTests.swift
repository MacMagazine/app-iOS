@testable import MacMagazineUILibrary
import Testing
import UIKit

@Suite("Artwork Tone")
struct ArtworkToneTests {
    private let card = CGSize(width: 300, height: 200)
    private let menu = CGRect(x: 246, y: 10, width: 44, height: 44)

    @Test("Should be dark only behind an almost black artwork", arguments: [
        (UIColor.black, true),
        (UIColor(white: 0.05, alpha: 1), true),
        (UIColor(white: 0.15, alpha: 1), false),
        (UIColor.darkGray, false),
        (UIColor.lightGray, false),
        (UIColor.white, false)
    ])
    func plainArtwork(color: UIColor, expected: Bool) async {
        let image = artwork(size: card, background: color)

        #expect(await ArtworkTone.isDark(image, behind: menu, in: card) == expected)
    }

    @Test("Should look only at the part behind the control")
    func localTone() async {
        let darkCorner = artwork(size: card, background: .white, spot: .black, in: menu)
        let lightCorner = artwork(size: card, background: .black, spot: .white, in: menu)

        #expect(await ArtworkTone.isDark(darkCorner, behind: menu, in: card))
        #expect(await !ArtworkTone.isDark(lightCorner, behind: menu, in: card))
    }

    @Test("Should ignore the sides cropped from a wider artwork")
    func croppedArtwork() {
        let rect = ArtworkTone.sampleRect(
            for: menu,
            in: card,
            imageSize: CGSize(width: 800, height: 400)
        )

        #expect(rect == CGRect(x: 592, y: 20, width: 88, height: 88))
    }

    @Test("Should have no sample without a size", arguments: [
        (CGSize.zero, CGSize(width: 800, height: 400)),
        (CGSize(width: 300, height: 200), CGSize.zero)
    ])
    func emptySizes(cardSize: CGSize, imageSize: CGSize) {
        #expect(ArtworkTone.sampleRect(for: menu, in: cardSize, imageSize: imageSize) == nil)
    }

    @Test("Should keep the default tone when the artwork has no pixels")
    func emptyArtwork() async {
        #expect(await !ArtworkTone.isDark(UIImage(), behind: menu, in: card))
    }
}

private extension ArtworkToneTests {
    func artwork(size: CGSize, background: UIColor, spot: UIColor? = nil, in rect: CGRect = .zero) -> UIImage {
        UIGraphicsImageRenderer(size: size).image { context in
            background.setFill()
            context.fill(CGRect(origin: .zero, size: size))
            spot?.setFill()
            context.fill(rect)
        }
    }
}
