import FeedLibrary
import MacMagazineLibrary
import MacMagazineUILibrary
import SwiftUI

public struct PodcastCardView: View {
    public let podcast: CardContent
    public let onPlay: () -> Void

    public init(podcast: CardContent, onPlay: @escaping () -> Void) {
        self.podcast = podcast
        self.onPlay = onPlay
    }

    public var body: some View {
        Button(action: onPlay) {
            StackedCardView(data: podcast)
        }
        .buttonStyle(.plain)
    }
}

#if DEBUG
#Preview {
    @Previewable @State var playing = false

    let podcast = PodcastDB(
        postId: "1",
        title: "MacMagazine no Ar #123: Especial WWDC 2024",
        subtitle: "Neste episódio especial, discutimos todas as novidades anunciadas na WWDC 2024",
        pubDate: Date(),
        artworkURL: "https://macmagazine.com.br/wp-content/uploads/2025/11/28-podcast-1260x709.jpg",
        podcastURL: "https://traffic.libsyn.com/secure/macmagazine/MacMagazine_no_Ar_001.mp3",
        podcastSize: 50_000_000,
        duration: "45:30",
        podcastFrame: "",
        favorite: false,
        playable: true
    )

    ZStack {
        Color.brown.ignoresSafeArea()

        PodcastCardView(
            podcast: podcast.toCardContent(using: nil, analytics: nil, screen: nil),
            onPlay: { playing.toggle() }
        )
        .padding()
    }
    .environment(\.theme, ThemeColor())
}
#endif
