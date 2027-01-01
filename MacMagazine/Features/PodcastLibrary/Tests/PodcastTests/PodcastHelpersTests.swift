import FeedLibrary
import Foundation
import MacMagazineLibrary
@testable import PodcastLibrary
import SwiftData
import SwiftUI
import Testing
import UIKit

@Suite("UIColor.perceivedBrightness Tests")
@MainActor
struct PerceivedBrightnessTests {

    @Test("Should be 0 for black and 1 for white")
    func extremes() {
        #expect(UIColor.black.perceivedBrightness == 0)
        #expect(abs(UIColor.white.perceivedBrightness - 1) < 0.0001)
    }

    @Test("Should weight channels by perceived luminance")
    func channelWeights() {
        #expect(abs(UIColor(red: 1, green: 0, blue: 0, alpha: 1).perceivedBrightness - 0.299) < 0.0001)
        #expect(abs(UIColor(red: 0, green: 1, blue: 0, alpha: 1).perceivedBrightness - 0.587) < 0.0001)
        #expect(abs(UIColor(red: 0, green: 0, blue: 1, alpha: 1).perceivedBrightness - 0.114) < 0.0001)
    }

    @Test("Should fall back to 0.5 when the color has no RGB representation")
    func nonRGBFallback() {
        let pattern = UIColor(patternImage: UIImage())

        #expect(pattern.perceivedBrightness == 0.5)
    }
}

@Suite("PodcastDB Extensions Tests")
@MainActor
struct PodcastDBExtensionsTests {

    @Test("Should map podcast fields into podcast card content")
    func toCardContent() {
        let podcast = PodcastDB(
            postId: "1",
            title: "Episode",
            artworkURL: "https://example.com/a.jpg",
            link: "https://example.com/ep",
            duration: "45:00",
            favorite: true
        )

        let content = podcast.toCardContent(using: nil, analytics: nil, screen: nil)

        #expect(content.title == "Episode")
        #expect(content.artworkUrl == "https://example.com/a.jpg")
        #expect(content.urlToShare == "https://example.com/ep")
        #expect(content.favorite)
        #expect(content.type.duration == "45:00")
    }

    @Test("Should toggle favorite only when a context is provided")
    func favoriteAction() {
        let storage = Database(models: [PodcastDB.self], inMemory: true)
        let podcast = PodcastDB(postId: "1")
        storage.context.insert(podcast)

        podcast.toCardContent(using: nil, analytics: nil, screen: nil).favoriteAction()
        #expect(podcast.favorite == false)

        podcast.toCardContent(using: storage.context, analytics: nil, screen: nil).favoriteAction()
        #expect(podcast.favorite)
    }

    @Test("Should show the progress in the card only after playing", arguments: [
        (0.0, nil), (1_350.0, 0.5), (2_695.0, 1.0)
    ] as [(Double, Double?)])
    func cardProgress(current: Double, expected: Double?) {
        let podcast = PodcastDB(postId: "1", duration: "45:00", current: current)

        let content = podcast.toCardContent(using: nil, analytics: nil, screen: nil)

        #expect(content.playbackProgress?.fraction == expected)
    }

    @Test("Should understand the durations of the feed", arguments: [
        ("55:25", 3_325.0), ("1:00:37", 3_637.0)
    ])
    func feedDuration(duration: String, seconds: Double) throws {
        let podcast = PodcastDB(postId: "1", duration: duration, current: seconds / 2)

        let progress = try #require(podcast.playbackProgress)

        #expect(abs(progress.fraction - 0.5) < 0.001)
    }
}

@Suite("BackgroundViewModel Tests")
@MainActor
struct BackgroundViewModelTests {

    @Test("Should fall back to black when there is no image data", arguments: [
        PodcastBackgroundGradientStyle.twoTone, .threeTone, .fourTone
    ])
    func nilData(style: PodcastBackgroundGradientStyle) async {
        let result = await BackgroundViewModel.updateBackgroundGradient(data: nil, backgroundGradientStyle: style)

        #expect(result.colors.count == 2)
        #expect(result.isDark == false)
    }

    @Test("Should fall back to black when the data is not an image")
    func invalidData() async {
        let result = await BackgroundViewModel.updateBackgroundGradient(
            data: Data("not an image".utf8),
            backgroundGradientStyle: .fourTone
        )

        #expect(result.colors == [.black, .black])
        #expect(result.isDark == false)
    }

    @Test("Should fall back to black for a missing or malformed artwork URL")
    func invalidURL() async {
        let missing = await BackgroundViewModel.updateBackgroundGradient(
            artworkURL: nil,
            backgroundGradientStyle: .twoTone
        )
        let malformed = await BackgroundViewModel.updateBackgroundGradient(
            artworkURL: "",
            backgroundGradientStyle: .twoTone
        )

        #expect(missing.colors == [.black, .black])
        #expect(malformed.colors == [.black, .black])
    }

    @Test("Should treat a solid black image as dark", arguments: [
        PodcastBackgroundGradientStyle.twoTone, .threeTone, .fourTone
    ])
    func darkImage(style: PodcastBackgroundGradientStyle) async {
        let result = await BackgroundViewModel.updateBackgroundGradient(
            data: solidImageData(.black),
            backgroundGradientStyle: style
        )

        #expect(result.isDark)
        #expect(!result.colors.isEmpty)
    }

    @Test("Should produce a gradient for a valid bright image")
    func brightImage() async {
        let result = await BackgroundViewModel.updateBackgroundGradient(
            data: solidImageData(.white),
            backgroundGradientStyle: .twoTone
        )

        #expect(result.colors.count >= 2)
    }
}

private func solidImageData(_ color: UIColor, side: CGFloat = 32) -> Data? {
    let renderer = UIGraphicsImageRenderer(size: CGSize(width: side, height: side))
    return renderer.pngData { context in
        color.setFill()
        context.fill(CGRect(x: 0, y: 0, width: side, height: side))
    }
}
