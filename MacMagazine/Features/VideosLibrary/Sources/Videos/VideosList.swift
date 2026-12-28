import SwiftUI
import YouTubeLibrary

/// The package's `Videos` has no room for a footer, so the favorites get a list of their own.
struct VideosList: View {
    let card: AdaptiveVideoCard
    let api: YouTubeAPI
    @Binding var scrollPosition: ScrollPosition
    let favorite: Bool
    let search: String

    var body: some View {
        if favorite && search.isEmpty {
            FavoriteVideosView(
                card: card,
                api: api,
                scrollPosition: $scrollPosition
            )
            .modelContext(api.context)
            .highDefinitionOnMac()
        } else {
            Videos(
                card: card,
                api: api,
                scrollPosition: $scrollPosition,
                favorite: favorite,
                search: search
            )
            .highDefinitionOnMac()
        }
    }
}
