import AnalyticsLibrary
import MacMagazineLibrary
import MacMagazineUILibrary
import SwiftData
import SwiftUI
import YouTubeLibrary

@MainActor
public struct AdaptiveVideoCard: VideoCard {
    public var accessibilityLabels: [YouTubeLibrary.CardLabel]?
    public var accessibilityButtons: [YouTubeLibrary.CardButton]?

    var context: ModelContext?
    var analytics: AnalyticsManager?

    public init() {}

    public init(
        context: ModelContext,
        analytics: AnalyticsManager?
    ) {
        self.context = context
        self.analytics = analytics
    }

    public func makeBody(data: VideoDB) -> some View {
        AdaptiveBody(data: data, context: context, analytics: analytics)
    }

    private struct AdaptiveBody: View {
        @Environment(\.theme) private var theme: ThemeColor
        @Environment(\.dynamicTypeSize) private var dynamicTypeSize
        @State private var activations = 0

        let data: VideoDB
        let context: ModelContext?
        let analytics: AnalyticsManager?

        private var refresher: VideoThumbnailRefresher { .shared }

        var body: some View {
            card
                .id(refresher.version(of: data.url))
                .task(id: ThumbnailCheck(url: data.url,
                                         generation: refresher.generation,
                                         activations: activations)) {
                    guard let url = data.url else { return }
                    await refresher.refresh(url)
                }
                // `scenePhase` reads as background here even with the app open.
                .onReceive(NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)) { _ in
                    activations += 1
                }
        }

        @ViewBuilder
        private var card: some View {
            if dynamicTypeSize.usesPrimaryCardLayout {
                let content = data.toCardContent(
                    using: context,
                    analytics: analytics
                )
                GlassCardView(data: content)
                    .draggablePost(content)
            } else {
                ClassicCard(buttonColor: theme.text.primary.color).makeBody(data: data)
                    .overlay(alignment: .top) { thumbnailProgress }
            }
        }

        // The package draws the thumbnail, always 16:9, at the top of the card.
        @ViewBuilder
        private var thumbnailProgress: some View {
            if data.url != nil, let progress = data.playbackProgress {
                Color.clear
                    .aspectRatio(16 / 9, contentMode: .fit)
                    .overlay(alignment: .bottom) { PlaybackProgressBar(progress: progress) }
                    .allowsHitTesting(false)
            }
        }
    }

    private struct ThumbnailCheck: Equatable {
        let url: URL?
        let generation: Int
        let activations: Int
    }
}

#if DEBUG
#Preview {
    @MainActor
    struct MMVideoDBPreview {
        static let sample = VideoDB(
            artworkURL: "https://i.ytimg.com/vi/5rKJeiG-Rug/sddefault.jpg",
            current: 42.0,
            duration: "PT4M46S".formattedYTDuration,
            favorite: true,
            likes: "782",
            pubDate: "2021-02-17T20:45:21Z",
            title: "Apresento-lhes o… iPhone Pocket?!",
            videoId: "VVVBel9Fc3prM1lqcVZMdzZvWGJTS1FBLmJxMDJMTWpjQ25z",
            views: "5663"
        )
    }

    return ZStack {
        Color.brown.ignoresSafeArea()
        VStack(spacing: 30) {
            AdaptiveVideoCard().makeBody(data: MMVideoDBPreview.sample)
            .padding()
        }
    }
}
#endif
