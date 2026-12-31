import Foundation
import Testing
import UIComponentsLibrary
@testable import VideosLibrary

@Suite("Video Catalog")
@MainActor
struct VideoCatalogTests {
    private actor ServiceMock: VideoCatalogServiceProtocol {
        private var stored: [Video]
        private var answers: [Result<[Video]?, URLError>]
        private(set) var requests = 0

        init(saved: [Video] = [], _ answers: [Result<[Video]?, URLError>]) {
            stored = saved
            self.answers = answers
        }

        func saved() -> [Video] { stored }
        func clear() { stored = [] }
        func latest() throws -> [Video]? {
            requests += 1
            return try answers.removeFirst().get()
        }
    }

    private static func date(_ day: Double) -> Date { Date(timeIntervalSince1970: day * 86_400) }

    private let older = makeVideo(id: "older", title: "AirPods Pro", pubDate: date(1))
    private let newer = makeVideo(id: "newer", title: "iPhone 17", pubDate: date(2))
    private let clip = makeVideo(id: "clip", title: "Corte do MacMagazine no Ar", pubDate: date(3), duration: "02:59")

    @Test("Should list the newest videos first, without the podcast clips")
    func order() async {
        let sut = VideoCatalog(service: ServiceMock([.success([older, clip, newer])]))
        #expect(sut.listStatus == .loading)

        await sut.load()

        #expect(sut.videos.map(\.id) == ["newer", "older"])
        #expect(sut.video(withID: "clip") == clip)
        #expect(sut.listStatus == .done)
    }

    @Test("Should only hide short videos that name the podcast")
    func clips() {
        #expect(clip.isPodcastClip)
        #expect(!makeVideo(title: "Corte do MacMagazine no Ar", duration: "03:01").isPodcastClip)
        #expect(!makeVideo(title: "MacMagazine no Ar #715", duration: "02:00").isPodcastClip)
    }

    @Test("Should not ask the website again before new videos can be there")
    func lifetime() async {
        var now = Self.date(10)
        let service = ServiceMock([.success([older]), .success([older, newer])])
        let sut = VideoCatalog(service: service, now: { now })

        await sut.load()
        now += 4 * 60
        await sut.load()
        #expect(await service.requests == 1)

        now += 60
        await sut.load()
        #expect(sut.videos.count == 2)
    }

    @Test("Should show the saved videos when there is no connection, and try again next time")
    func offline() async {
        let service = ServiceMock(saved: [older], [.failure(URLError(.notConnectedToInternet)), .success([older, newer])])
        let sut = VideoCatalog(service: service)

        await sut.load()
        #expect(sut.videos == [older])
        #expect(sut.status == .failed)
        #expect(sut.listStatus == .done)

        await sut.load()
        #expect(sut.videos.count == 2)
    }

    @Test("Should offer to try again when there is nothing to show")
    func failure() async {
        let sut = VideoCatalog(service: ServiceMock([.failure(URLError(.timedOut))]))

        await sut.load()

        #expect(sut.videos.isEmpty)
        #expect(sut.listStatus == .done)
    }

    @Test("Should keep the list when it did not change")
    func notModified() async {
        let sut = VideoCatalog(service: ServiceMock(saved: [older], [.success(nil)]))

        await sut.load()

        #expect(sut.videos == [older])
        #expect(sut.status == .done)
    }

    @Test("Should download once when two screens ask at the same time")
    func simultaneous() async {
        let service = ServiceMock([.success([older])])
        let sut = VideoCatalog(service: service)

        async let first: Void = sut.load()
        async let second: Void = sut.load()
        _ = await (first, second)

        #expect(await service.requests == 1)
    }

    @Test("Should be ready to search with the saved videos, without using the network")
    func prepare() async {
        let service = ServiceMock(saved: [older], [])
        let sut = VideoCatalog(service: service)

        await sut.prepare()

        #expect(sut.videos == [older])
        #expect(await service.requests == 0)
    }

    @Test("Should download again after a reset")
    func reset() async {
        let service = ServiceMock([.success([older]), .success([newer])])
        let sut = VideoCatalog(service: service)
        await sut.load()

        await sut.reset()

        #expect(sut.videos == [newer])
    }

    @Test("Should find every word of the title, in any order, ignoring accents and case", arguments: [
        ("iphone 17", ["iPhone 17: análise", "O novo iPhone 17e"]),
        ("ANALISE iphone", ["iPhone 17: análise", "Análise do iPhone 7 em 2017"]),
        ("pods", ["Os AirPods Pro"]),
        ("17", ["iPhone 17: análise", "O novo iPhone 17e"]),
        ("apple watch", []),
        ("—", [])
    ])
    func matching(text: String, expected: [String]) async {
        let titles = ["iPhone 17: análise", "O novo iPhone 17e", "Análise do iPhone 7 em 2017", "Os AirPods Pro"]
        let videos = titles.enumerated().map { makeVideo(id: "\($0)", title: $1, pubDate: Self.date(Double(100 - $0))) }
        let sut = VideoCatalog(service: ServiceMock([.success(videos)]))
        await sut.load()

        #expect(sut.videos(matching: text).map(\.title) == expected)
    }

    // MARK: - Favorites

    private func record(_ video: Video, favorite: Bool = true) -> VideoDB {
        let record = VideoDB(video, modifiedAt: Date())
        record.favorite = favorite
        return record
    }

    @Test("Should list the favorites with the current data, including clips, and leave out deleted videos")
    func favorites() async {
        let outdated = makeVideo(id: "newer", title: "Old title", pubDate: Self.date(2))
        let records = [
            record(outdated), record(clip), record(older, favorite: false), record(makeVideo(id: "deleted"))
        ].byVideoID
        let sut = VideoCatalog(service: ServiceMock([.success([older, clip, newer])]))
        await sut.load()

        #expect(sut.favorites(in: records) == [clip, newer])
    }

    @Test("Should list every favorite, as it was saved, while there is no catalog")
    func favoritesWithoutCatalog() {
        let sut = VideoCatalog(service: ServiceMock([]))

        #expect(sut.favorites(in: [record(older), record(newer)].byVideoID) == [newer, older])
    }
}
