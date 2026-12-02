import Foundation
@testable import PodcastLibrary
import Testing
import UIKit

@Suite("UIImage Gradient Colors Tests")
struct UIImageGradientTests {

    // MARK: - No usable pixels

    @Test("Should return nil when the image has no bitmap")
    func emptyImage() {
        let image = UIImage()

        #expect(image.twoToneGradientColors() == nil)
        #expect(image.threeToneGradientColors() == nil)
        #expect(image.fourToneGradientColors() == nil)
    }

    // MARK: - Tone counts

    @Test("Should return as many tones as the style asks for")
    func toneCounts() {
        let image = solidImage(UIColor(red: 0.2, green: 0.5, blue: 0.8, alpha: 1))

        #expect(image.twoToneGradientColors() != nil)
        #expect(image.threeToneGradientColors()?.count == 3)
        #expect(image.fourToneGradientColors()?.count == 4)
    }

    // MARK: - Ordering and clamping

    @Test("Should go from lighter to darker for a mid-tone image")
    func lightToDark() throws {
        let image = solidImage(UIColor(red: 0.2, green: 0.5, blue: 0.8, alpha: 1))

        let two = try #require(image.twoToneGradientColors())
        let three = try #require(image.threeToneGradientColors())
        let four = try #require(image.fourToneGradientColors())

        #expect(two.0.brightness > two.1.brightness)
        #expect(three.map(\.brightness) == three.map(\.brightness).sorted(by: >))
        #expect(four.map(\.brightness) == four.map(\.brightness).sorted(by: >))
    }

    @Test("Should keep a floor of brightness for a black image")
    func blackImageFloor() throws {
        let image = solidImage(.black)

        let two = try #require(image.twoToneGradientColors())

        #expect(abs(two.1.brightness - 0.1) < 0.01)
    }

    @Test("Should cap brightness at 1 and raise saturation floor for a white image")
    func whiteImageCaps() throws {
        let image = solidImage(.white)

        let two = try #require(image.twoToneGradientColors())

        #expect(abs(two.0.brightness - 1) < 0.01)
        #expect(abs(two.0.saturation - 0.2) < 0.01)
    }

    @Test("Should produce fully opaque colors")
    func opaqueOutput() throws {
        let image = solidImage(UIColor(red: 0.9, green: 0.1, blue: 0.3, alpha: 1))

        let four = try #require(image.fourToneGradientColors())

        for color in four {
            var alpha: CGFloat = 0
            color.getRed(nil, green: nil, blue: nil, alpha: &alpha)
            #expect(alpha == 1)
        }
    }
}

// MARK: - Helpers

private func solidImage(_ color: UIColor, side: CGFloat = 8) -> UIImage {
    UIGraphicsImageRenderer(size: CGSize(width: side, height: side)).image { context in
        color.setFill()
        context.fill(CGRect(x: 0, y: 0, width: side, height: side))
    }
}

private extension UIColor {
    var brightness: CGFloat {
        var value: CGFloat = 0
        getHue(nil, saturation: nil, brightness: &value, alpha: nil)
        return value
    }

    var saturation: CGFloat {
        var value: CGFloat = 0
        getHue(nil, saturation: &value, brightness: nil, alpha: nil)
        return value
    }
}
