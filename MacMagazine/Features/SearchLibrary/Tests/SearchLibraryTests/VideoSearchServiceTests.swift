import Foundation
@testable import SearchLibrary
import Testing
@testable import VideosLibrary

@Suite("VideoSearchService Tests")
@MainActor
struct VideoSearchServiceTests {
    private struct CatalogServiceMock: VideoCatalogServiceProtocol {
        let videos: [Video]
        func saved() async -> [Video] { videos }
        func latest() async throws -> [Video]? { nil }
        func clear() async {}
    }

    private let processor = QueryProcessor()

    private func makeSUT(_ titles: [String]) -> VideoSearchService {
        let videos = titles.enumerated().map { index, title in
            Video(id: title, title: title, pubDate: Date(timeIntervalSince1970: Double(1_000 - index)), duration: "05:00")
        }
        return VideoSearchService(catalog: VideoCatalog(service: CatalogServiceMock(videos: videos)))
    }

    @Test("Should ignore the words that describe the search", arguments: [
        "iphone 17", "vídeo do iPhone 17", "YouTube iphone 17 recente", "sobre o iPhone 17"
    ])
    func query(text: String) async {
        let sut = makeSUT(["Análise do iPhone 17", "iPhone 16"])

        let results = await sut.search(intent: processor.process(text), limit: nil)

        #expect(results.map(\.id) == ["Análise do iPhone 17"])
        #expect(results.first?.type == .video)
    }

    @Test("Should search the whole text when it has only words that would be ignored")
    func onlyIgnoredWords() async {
        let results = await makeSUT(["Como mais", "Outro"]).search(intent: processor.process("como mais"), limit: nil)

        #expect(results.map(\.id) == ["Como mais"])
    }

    @Test("Should keep the newest videos when there is a limit")
    func limit() async {
        let sut = makeSUT(["iPad 1", "iPad 2", "iPad 3"])

        #expect(await sut.search(intent: processor.process("ipad"), limit: 2).map(\.id) == ["iPad 1", "iPad 2"])
        #expect(await sut.search(intent: processor.process("ipad"), limit: nil).count == 3)
    }

    @Test("Should not search videos when only another type is wanted")
    func otherType() async {
        let results = await makeSUT(["Podcast iPad"]).search(intent: processor.process("podcast ipad"), limit: nil)

        #expect(results.isEmpty)
    }
}
