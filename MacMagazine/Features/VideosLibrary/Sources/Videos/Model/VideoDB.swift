import Foundation
import SwiftData

/// What the app keeps about a video: whether it is a favorite and where it stopped.
///
/// The name and the properties are the ones of the model used up to version 5.1.4, so that its records
/// and the ones in iCloud are still read. Changing them loses the favorites.
@Model
public final class VideoDB {
    public var artworkURL: String = ""
    /// Saved position, in seconds.
    public var current: Double = 0.0
    /// Formatted duration, such as "04:13" or "01:02:30".
    public var duration: String = ""
    public var favorite: Bool = false
    public var likes: String = ""
    /// Publication date in ISO 8601 format.
    public var pubDate: String = ""
    public var title: String = ""
    public var videoId: String = ""
    public var views: String = ""
    /// When the person last changed `favorite`.
    public var modifiedAt: Date = Date()

    public init(
        artworkURL: String,
        current: Double,
        duration: String,
        favorite: Bool,
        likes: String,
        pubDate: String,
        title: String,
        videoId: String,
        views: String,
        modifiedAt: Date = Date()
    ) {
        self.artworkURL = artworkURL
        self.current = current
        self.duration = duration
        self.favorite = favorite
        self.likes = likes
        self.pubDate = pubDate
        self.title = title
        self.videoId = videoId
        self.views = views
        self.modifiedAt = modifiedAt
    }
}
