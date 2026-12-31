import Foundation
import SwiftData

/// Reads and writes the favorites and the positions. A video only gets a record when it needs one.
struct SavedVideos {
    let context: ModelContext

    func record(of videoID: String) -> VideoDB? {
        let descriptor = FetchDescriptor<VideoDB>(
            predicate: #Predicate { $0.videoId == videoID },
            sortBy: [SortDescriptor(\.modifiedAt, order: .reverse)]
        )
        return (try? context.fetch(descriptor))?.first
    }

    func toggleFavorite(_ video: Video) {
        let record = record(of: video.id) ?? insert(video)
        record.toggleFavorite()
        try? context.save()
    }

    func save(position: Double, of video: Video) {
        guard position.isFinite, position >= 0 else { return }
        let record = record(of: video.id) ?? insert(video)
        record.current = position
        try? context.save()
    }
}

private extension SavedVideos {
    /// The date is the oldest one because nothing was said about it being a favorite. A newer date would
    /// win over a favorite that is still on its way from iCloud.
    func insert(_ video: Video) -> VideoDB {
        let record = VideoDB(video, modifiedAt: Date(timeIntervalSince1970: 0))
        context.insert(record)
        return record
    }
}
