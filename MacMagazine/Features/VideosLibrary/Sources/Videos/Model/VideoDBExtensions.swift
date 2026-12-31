import Foundation
import MacMagazineLibrary
import SwiftData

extension VideoDB {
    convenience init(_ video: Video, modifiedAt: Date) {
        self.init(
            artworkURL: video.artworkURL,
            current: 0,
            duration: video.duration,
            favorite: false,
            likes: String(video.likes),
            pubDate: video.pubDate.formatted(.iso8601),
            title: video.title,
            videoId: video.id,
            views: String(video.views),
            modifiedAt: modifiedAt
        )
    }

    /// The video as it was when the record was made, for when the catalog is not available.
    var video: Video {
        Video(
            id: videoId,
            title: title,
            pubDate: (try? Date(pubDate, strategy: .iso8601)) ?? .distantPast,
            duration: duration,
            views: Int(views) ?? 0,
            likes: Int(likes) ?? 0,
            artworkURL: artworkURL
        )
    }
}

public extension [VideoDB] {
    /// iCloud can bring more than one record for a video until they are merged. The newest one counts.
    var byVideoID: [String: VideoDB] {
        Dictionary(map { ($0.videoId, $0) }) { one, other in
            one.modifiedAt >= other.modifiedAt ? one : other
        }
    }
}

extension VideoDB: ModelFavoritable {
    public static func deleteNonFavorites(using context: ModelContext?) {
        let descriptor = FetchDescriptor(predicate: #Predicate<VideoDB> { !$0.favorite })
        guard let context,
              let data = try? context.fetch(descriptor) else { return }
        data.forEach { context.delete($0) }
        try? context.save()
    }

    public func toggleFavorite() {
        favorite.toggle()
        modifiedAt = Date()
    }
}

extension VideoDB: ModelDuplicable {
    public static func deduplicate(using context: ModelContext?) {
        let descriptor = FetchDescriptor<VideoDB>()
        guard let context,
              let data = try? context.fetch(descriptor) else { return }

        Dictionary(grouping: data, by: \.videoId).values.forEach { group in
            let records = group.sorted { $0.modifiedAt > $1.modifiedAt }
            // Playing does not change `modifiedAt`, so the position may be only in an older record.
            if let survivor = records.first, survivor.current == 0,
               let played = records.first(where: { $0.current > 0 }) {
                survivor.current = played.current
            }
            records.dropFirst().forEach { context.delete($0) }
        }
        try? context.save()
    }
}
