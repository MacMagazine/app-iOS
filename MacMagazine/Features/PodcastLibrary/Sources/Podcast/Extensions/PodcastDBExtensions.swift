import FeedLibrary
import Foundation
import MacMagazineAnalytics
import MacMagazineLibrary
import MacMagazineUILibrary
import SwiftData

public extension PodcastDB {
    var playbackProgress: PlaybackProgress? {
        PlaybackProgress(current: current, duration: duration)
    }

    @MainActor
    func toCardContent(
        using context: ModelContext?,
        analytics: AnalyticsManager?,
        screen: String?
    ) -> CardContent {
        let type = CardContentType.podcast(duration: self.duration)
        return CardContent(
            type: type,
            analytics: analytics,
            title: self.title,
            pubDate: self.pubDate,
            artworkUrl: self.artworkURL,
            urlToShare: self.link,
            favorite: self.favorite,
            playbackProgress: self.playbackProgress,
            favoriteAction: { [weak self] in
                guard let self, let context else { return }
                self.toggleFavorite()
                try? context.save()
                analytics?.track(.buttonTap(
                    buttonId: AnalyticsConstants.ButtonID.podcastFavorite.id,
                    screen: screen ?? type.screenName
                ))
            }
        )
    }
}
