import Foundation
import MacMagazineAnalytics
import MacMagazineLibrary
import MacMagazineUILibrary
import SwiftData

extension Video {
    func playbackProgress(in record: VideoDB?) -> PlaybackProgress? {
        record.flatMap { PlaybackProgress(current: $0.current, duration: duration) }
    }

    @MainActor
    func toCardContent(
        record: VideoDB?,
        using context: ModelContext?,
        analytics: AnalyticsManager?
    ) -> CardContent {
        let type = CardContentType.video(
            views: views.formatted(.number),
            likes: likes.formatted(.number),
            duration: duration
        )
        return CardContent(
            type: type,
            analytics: analytics,
            title: title,
            pubDate: pubDate,
            artworkUrl: artworkURL,
            urlToShare: url,
            favorite: record?.favorite == true,
            playbackProgress: playbackProgress(in: record),
            favoriteAction: {
                guard let context else { return }
                SavedVideos(context: context).toggleFavorite(self)
                analytics?.track(.buttonTap(
                    buttonId: AnalyticsConstants.ButtonID.videoFavorite.id,
                    screen: type.screenName
                ))
            }
        )
    }
}
