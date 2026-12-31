import Foundation
import Testing
@testable import VideosLibrary

@Suite("Video Catalog Service")
struct VideoCatalogServiceTests {
    private struct Answer {
        var status = 200
        var body = Data()
        var etag: String?
    }

    private actor Server {
        private(set) var tags: [String?] = []
        private var answers: [Answer]

        init(_ answers: [Answer]) { self.answers = answers }

        func answer(_ request: URLRequest) throws -> (Data, URLResponse) {
            tags.append(request.value(forHTTPHeaderField: "If-None-Match"))
            let answer = answers.removeFirst()
            guard let url = request.url, let response = HTTPURLResponse(
                url: url,
                statusCode: answer.status,
                httpVersion: nil,
                headerFields: answer.etag.map { ["ETag": $0] }
            ) else { throw URLError(.badServerResponse) }
            return (answer.body, response)
        }
    }

    private let folder = URL.temporaryDirectory.appending(path: UUID().uuidString)
    private let list = Data("""
        {"version":1,"videos":[
        {"id":"new","title":"iPhone “17” & cia","date":"2026-12-31T11:05:12Z","duration":253,"views":1200,"likes":30,"image":"https://i.ytimg.com/a.jpg"},
        {"id":"old","title":"Podcast","date":"2009-08-05T05:54:51Z","duration":3630,"views":0,"likes":0,"image":""}
        ]}
        """.utf8)

    private func service(_ server: Server) -> VideoCatalogService {
        VideoCatalogService(folder: folder) { try await server.answer($0) }
    }

    @Test("Should read the published list and keep it for later")
    func downloadsAndSaves() async throws {
        let sut = service(Server([Answer(body: list, etag: "\"1\"")]))

        #expect(await sut.saved().isEmpty)
        let videos = try #require(try await sut.latest())

        #expect(videos.map(\.id) == ["new", "old"])
        #expect(videos[0].title == "iPhone “17” & cia")
        #expect(videos[0].duration == "04:13")
        #expect(videos[0].views == 1200)
        #expect(videos[0].pubDate == Date(timeIntervalSince1970: 1_798_715_112))
        #expect(videos[1].duration == "01:00:30")
        #expect(await sut.saved() == videos)
    }

    @Test("Should not download again a list that did not change")
    func conditionalRequest() async throws {
        let server = Server([Answer(body: list, etag: "\"1\""), Answer(status: 304)])
        let sut = service(server)

        _ = try await sut.latest()

        #expect(try await sut.latest() == nil)
        #expect(await server.tags == [nil, "\"1\""])
        #expect(await sut.saved().count == 2)
    }

    @Test("Should reject an answer that is not a list and keep the saved one", arguments: [
        (200, "<?xml version=\"1.0\"?><rss></rss>"),
        (200, "{\"version\":1,\"videos\":[]}"),
        (403, "<html>challenge</html>"),
        (503, "")
    ])
    func rejectsWrongAnswers(status: Int, body: String) async throws {
        let sut = service(Server([Answer(body: list, etag: "\"1\""), Answer(status: status, body: Data(body.utf8), etag: "\"2\"")]))
        _ = try await sut.latest()

        await #expect(throws: (any Error).self) { try await sut.latest() }
        #expect(await sut.saved().count == 2)
    }

    @Test("Should download everything after being cleared")
    func clear() async throws {
        let server = Server([Answer(body: list, etag: "\"1\""), Answer(body: list, etag: "\"1\"")])
        let sut = service(server)
        _ = try await sut.latest()

        await sut.clear()

        #expect(await sut.saved().isEmpty)
        #expect(try await sut.latest()?.count == 2)
        #expect(await server.tags == [nil, nil])
    }
}
