import Foundation
import MacMagazineLibrary
import SwiftData
@testable import VideosLibrary

func makeVideo(
    id: String = "id",
    title: String = "Title",
    pubDate: Date = Date(timeIntervalSince1970: 1_600_000_000),
    duration: String = "01:00",
    views: Int = 10,
    likes: Int = 5
) -> Video {
    Video(
        id: id,
        title: title,
        pubDate: pubDate,
        duration: duration,
        views: views,
        likes: likes,
        artworkURL: "https://example.com/\(id).jpg"
    )
}

@MainActor
func makeContext() -> ModelContext {
    ModelContext(Database(models: [VideoDB.self], inMemory: true).sharedModelContainer)
}
