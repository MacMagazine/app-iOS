import Foundation
import SwiftData
import Testing
@testable import VideosLibrary

@Suite("Saved Videos")
@MainActor
struct SavedVideosTests {
    private let context = makeContext()
    private var sut: SavedVideos { SavedVideos(context: context) }
    private var records: [VideoDB] { (try? context.fetch(FetchDescriptor<VideoDB>())) ?? [] }

    @Test("Should create the record of a video when it becomes a favorite")
    func favorite() {
        let start = Date()
        sut.toggleFavorite(makeVideo(id: "a", title: "A"))

        #expect(records.map(\.videoId) == ["a"])
        #expect(records.first?.title == "A")
        #expect(records.first?.favorite == true)
        #expect((records.first?.modifiedAt ?? .distantPast) >= start)

        sut.toggleFavorite(makeVideo(id: "a"))
        #expect(records.map(\.favorite) == [false])
    }

    @Test("Should save the position in the record that already exists, without touching the favorite")
    func position() {
        let date = Date(timeIntervalSince1970: 1_000)
        let record = VideoDB(makeVideo(id: "a"), modifiedAt: date)
        record.favorite = true
        context.insert(record)

        sut.save(position: 12.5, of: makeVideo(id: "a"))

        #expect(records.count == 1)
        #expect(record.current == 12.5)
        #expect(record.favorite)
        #expect(record.modifiedAt == date)
    }

    @Test("Should not let a record made by playing win over a favorite that arrives from iCloud")
    func playedBeforeSync() {
        sut.save(position: 30, of: makeVideo(id: "a"))
        let synced = VideoDB(makeVideo(id: "a"), modifiedAt: Date(timeIntervalSince1970: 1_000))
        synced.favorite = true
        context.insert(synced)

        VideoDB.deduplicate(using: context)

        #expect(records.map(\.favorite) == [true])
        #expect(records.map(\.current) == [30])
    }

    @Test("Should ignore positions that make no sense", arguments: [Double.nan, .infinity, -1])
    func invalidPosition(position: Double) {
        sut.save(position: position, of: makeVideo())

        #expect(records.isEmpty)
    }

    @Test("Should use the newest record of a repeated video")
    func repeated() {
        let old = VideoDB(makeVideo(id: "a"), modifiedAt: Date(timeIntervalSince1970: 1))
        let new = VideoDB(makeVideo(id: "a"), modifiedAt: Date(timeIntervalSince1970: 2))
        [new, old].forEach { context.insert($0) }

        #expect(sut.record(of: "a") === new)
        #expect([old, new].byVideoID["a"] === new)
        #expect([new, old].byVideoID["a"] === new)
    }
}
