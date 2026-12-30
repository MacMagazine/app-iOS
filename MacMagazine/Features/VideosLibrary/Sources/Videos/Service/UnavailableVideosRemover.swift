import Foundation
import NetworkLibrary
import SwiftData
import YouTubeLibrary

/// Removes saved videos that were deleted or made private on YouTube.
///
/// YouTube leaves those out of the answer when asked for videos by id.
@MainActor
struct UnavailableVideosRemover {
    let apiKey: String
    var fetch: @Sendable (URL) async throws -> Data = { url in
        try await NetworkFactory.make().get(url: url, headers: nil)
    }

    private let batchSize = 50

    func remove(from context: ModelContext, keeping playingId: String?) async throws {
        let ids = Set(try context.fetch(FetchDescriptor<VideoDB>()).map(\.videoId)).subtracting([""])
        let available = try await availableIds(among: ids.sorted())

        // Not one video left is more likely a broken answer than a channel wiped out.
        guard !available.isEmpty else { return }

        let unavailable = ids.subtracting(available).subtracting([playingId].compactMap { $0 })
        guard !unavailable.isEmpty else { return }

        try context.fetch(FetchDescriptor<VideoDB>())
            .filter { unavailable.contains($0.videoId) }
            .forEach { context.delete($0) }
        try context.save()
    }
}

private extension UnavailableVideosRemover {
    func availableIds(among ids: [String]) async throws -> Set<String> {
        var available = Set<String>()
        for start in stride(from: 0, to: ids.count, by: batchSize) {
            let batch = ids[start..<min(start + batchSize, ids.count)]
            let data = try await fetch(url(for: batch))
            guard let items = try JSONDecoder().decode(YouTube.self, from: data).items else {
                throw NetworkAPIError.decoding
            }
            available.formUnion(items.compactMap(\.id))
        }
        return available
    }

    func url(for ids: ArraySlice<String>) throws -> URL {
        var components = URLComponents(string: "https://www.googleapis.com/youtube/v3/videos")
        components?.queryItems = [
            URLQueryItem(name: "part", value: "id"),
            URLQueryItem(name: "id", value: ids.joined(separator: ",")),
            URLQueryItem(name: "key", value: apiKey)
        ]
        guard let url = components?.url else { throw NetworkAPIError.network }
        return url
    }
}
