import Foundation
import Testing
@testable import VideosLibrary

@Suite("Video Thumbnail Refresher")
@MainActor
struct VideoThumbnailRefresherTests {
    private let url: URL
    private let defaults: UserDefaults
    private let server = ThumbnailServer()
    private let store = ThumbnailStore()
    private let clock = Clock()

    init() throws {
        url = try #require(URL(string: "https://i.ytimg.com/vi/id/maxresdefault.jpg"))
        defaults = try #require(UserDefaults(suiteName: "VideoThumbnailRefresherTests-\(UUID().uuidString)"))
        store.images[url] = Data("cached".utf8)
    }

    @Test("Replaces the cached image when YouTube has a new one at the same address")
    func replacesChangedImage() async {
        let refresher = makeRefresher()
        await server.publish("announcement", etag: "1")
        await refresher.refresh(url)
        let version = refresher.version(of: url)

        await server.publish("recording", etag: "2")
        clock.advance(minutes: 6)
        await refresher.refresh(url)

        #expect(store.images[url] == Data("recording".utf8))
        #expect(refresher.version(of: url) == version + 1)
    }

    @Test("Keeps the image when it did not change, even after a relaunch")
    func keepsUnchangedImage() async {
        await server.publish("announcement", etag: "1")
        await makeRefresher().refresh(url)

        let relaunched = makeRefresher()
        await relaunched.refresh(url)

        #expect(relaunched.version(of: url) == 0)
        #expect(await server.statusCodes == [200, 304])
    }

    @Test("Asks once within five minutes, unless told to check again")
    func limitsChecks() async {
        let refresher = makeRefresher()
        await server.publish("announcement", etag: "1")

        await refresher.refresh(url)
        await refresher.refresh(url)
        #expect(await server.statusCodes.count == 1)

        refresher.recheck()
        await refresher.refresh(url)
        #expect(refresher.generation == 1)
        #expect(await server.statusCodes.count == 2)
    }

    @Test("Leaves an image that was never downloaded to the card")
    func ignoresUncachedImage() async {
        store.images = [:]
        await makeRefresher().refresh(url)

        #expect(await server.statusCodes.isEmpty)
    }

    @Test("Keeps the image after a failed answer and tries again", arguments: [404, 500])
    func retriesAfterFailure(statusCode: Int) async {
        let refresher = makeRefresher()
        await server.fail(with: statusCode)
        await refresher.refresh(url)
        #expect(store.images[url] == Data("cached".utf8))
        #expect(refresher.version(of: url) == 0)

        await server.publish("recording", etag: "2")
        await refresher.refresh(url)
        #expect(store.images[url] == Data("recording".utf8))
    }

    @Test("Asks for the image again when it could not be saved")
    func retriesAfterFailedSave() async {
        let refresher = makeRefresher()
        await server.publish("recording", etag: "2")
        store.canSave = false
        await refresher.refresh(url)
        #expect(refresher.version(of: url) == 0)

        store.canSave = true
        await refresher.refresh(url)
        #expect(store.images[url] == Data("recording".utf8))
    }
}

private extension VideoThumbnailRefresherTests {
    func makeRefresher() -> VideoThumbnailRefresher {
        VideoThumbnailRefresher(
            defaults: defaults,
            cache: ThumbnailCache(
                contains: { [store] in store.images[$0] != nil },
                store: { [store] data, url in
                    guard store.canSave else { return false }
                    store.images[url] = data
                    return true
                }
            ),
            now: { [clock] in clock.date },
            fetch: { [server] in try await server.answer($0) }
        )
    }
}

@MainActor
private final class ThumbnailStore {
    var images: [URL: Data] = [:]
    var canSave = true
}

@MainActor
private final class Clock {
    private(set) var date = Date(timeIntervalSince1970: 0)

    func advance(minutes: Double) { date += minutes * 60 }
}

private actor ThumbnailServer {
    private(set) var statusCodes: [Int] = []
    private var image = Data()
    private var etag = ""
    private var failure: Int?

    func publish(_ image: String, etag: String) {
        self.image = Data(image.utf8)
        self.etag = etag
        failure = nil
    }

    func fail(with statusCode: Int) { failure = statusCode }

    func answer(_ request: URLRequest) throws -> (Data, URLResponse) {
        let isUnchanged = request.value(forHTTPHeaderField: "If-None-Match") == etag
        let statusCode = failure ?? (isUnchanged ? 304 : 200)
        statusCodes.append(statusCode)
        guard let url = request.url,
              let response = HTTPURLResponse(url: url,
                                             statusCode: statusCode,
                                             httpVersion: nil,
                                             headerFields: ["ETag": etag]) else { throw URLError(.badServerResponse) }
        return (statusCode == 200 ? image : Data(), response)
    }
}
