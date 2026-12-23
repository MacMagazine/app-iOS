import Foundation
import StorageLibrary
import SwiftData
import Testing
@testable import VideosLibrary
import YouTubeLibrary

@Suite("Unavailable Videos Remover")
@MainActor
struct UnavailableVideosRemoverTests {
    private let storage = Database(models: [VideoDB.self], inMemory: true)
    private var context: ModelContext { storage.sharedModelContainer.mainContext }

    @Test("Removes videos YouTube no longer returns, favorites included")
    func removesUnavailable() async throws {
        save("public")
        save("deleted")
        save("private", favorite: true)

        try await remover(returning: ["public"]).remove(from: context, keeping: nil)

        #expect(try savedIds() == ["public"])
    }

    @Test("Keeps the video being played")
    func keepsPlaying() async throws {
        save("public")
        save("playing")

        try await remover(returning: ["public"]).remove(from: context, keeping: "playing")

        #expect(try savedIds() == ["playing", "public"])
    }

    @Test("Removes nothing when the request fails or the answer has no videos",
          arguments: [#"{"items": []}"#, #"{"error": {"code": 403}}"#, "not json"])
    func keepsOnBadAnswer(answer: String) async throws {
        save("public")
        let remover = UnavailableVideosRemover(apiKey: "key") { _ in Data(answer.utf8) }

        try? await remover.remove(from: context, keeping: nil)

        #expect(try savedIds() == ["public"])
    }

    @Test("Asks in batches of 50 and removes a last batch that is entirely gone")
    func asksInBatches() async throws {
        let kept = (0..<50).map { String(format: "a%02d", $0) }
        kept.forEach { save($0) }
        save("z-deleted")

        try await remover(returning: kept).remove(from: context, keeping: nil)

        #expect(try savedIds() == kept)
    }
}

private extension UnavailableVideosRemoverTests {
    func remover(returning available: [String]) -> UnavailableVideosRemover {
        UnavailableVideosRemover(apiKey: "key") { url in
            let query = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems
            let asked = query?.first { $0.name == "id" }?.value?.components(separatedBy: ",") ?? []
            #expect(asked.count <= 50)
            let items = asked.filter(available.contains).map { ["id": $0] }
            return try JSONEncoder().encode(["items": items])
        }
    }

    func save(_ videoId: String, favorite: Bool = false) {
        context.insert(VideoDB(artworkURL: "",
                               current: 0,
                               duration: "",
                               favorite: favorite,
                               likes: "",
                               pubDate: "",
                               title: videoId,
                               videoId: videoId,
                               views: ""))
    }

    func savedIds() throws -> [String] {
        try context.fetch(FetchDescriptor<VideoDB>()).map(\.videoId).sorted()
    }
}
