import MacMagazineLibrary
import SwiftUI
import UIComponentsLibrary
import UtilityLibrary

/// Video and podcast card for accessibility text sizes, when the title no longer fits over the artwork.
public struct StackedCardView: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.theme) private var theme: ThemeColor

    private let data: CardContent

    public init(data: CardContent) {
        self.data = data
    }

    public var body: some View {
        VStack(spacing: 0) {
            thumbnail
            metadata
        }
        .background(.background)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

// MARK: - Thumbnail -

private extension StackedCardView {
    @ViewBuilder
    var thumbnail: some View {
        if let url = URL(string: data.artworkUrl) {
            Color.clear
                .aspectRatio(data.aspectRatio ?? 16 / 9, contentMode: .fit)
                .overlay { RetryingAsyncImage(url: url, contentMode: .fill) }
                .clipped()
                .overlay(alignment: .bottomTrailing) { duration }
                .overlay(alignment: .bottom) { progressBar }
        }
    }

    @ViewBuilder
    var duration: some View {
        if !data.type.duration.isEmpty {
            MetadataDuration(text: data.type.duration)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity, alignment: .trailing)
                .padding(.top, 30)
                .background(gradient)
        }
    }

    var gradient: LinearGradient {
        LinearGradient(
            stops: [
                .init(color: .black.opacity(0), location: 0),
                .init(color: .black.opacity(0.6), location: 0.4),
                .init(color: .black.opacity(0.95), location: 1)
            ],
            startPoint: .top,
            endPoint: .bottom
        )
    }

    @ViewBuilder
    var progressBar: some View {
        if let progress = data.playbackProgress {
            PlaybackProgressBar(progress: progress)
        }
    }
}

// MARK: - Content block -

private extension StackedCardView {
    var metadata: some View {
        VStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(data.pubDate.toTimeAgoDisplay(showTime: false))
                    .font(.caption)
                Text(data.title)
                    .font(.headline)
                    .fontWeight(.bold)
                    .multilineTextAlignment(.leading)
                    .lineLimit(3, reservesSpace: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            statistics
            buttons
        }
        // Inside a button, the hierarchical `.primary` takes the color of the button.
        .foregroundStyle(Color.primary)
        .padding(.horizontal)
        .padding(.vertical, 10)
    }

    @ViewBuilder
    var statistics: some View {
        if let views = data.type.views,
           let likes = data.type.likes {
            let layout = typeSize >= .accessibility4
                ? AnyLayout(VStackLayout(spacing: 12))
                : AnyLayout(HStackLayout(spacing: 20))

            layout {
                MetadataContent(image: "chart.bar", text: views)
                MetadataContent(image: "hand.thumbsup", text: likes)
            }
            .font(.footnote)
            .lineLimit(1)
        }
    }

    var buttons: some View {
        HStack(spacing: 20) {
            FavoriteButton(favorite: data.favorite, action: data.favoriteAction)
            ShareButton(title: data.title, url: data.urlToShare)
        }
        .foregroundStyle(theme.text.primary.color ?? .primary)
    }
}

#if DEBUG
#Preview {
    ZStack {
        Color.brown.ignoresSafeArea()
        ScrollView {
            VStack(spacing: 30) {
                StackedCardView(data: ContentPreview.video)
                StackedCardView(data: ContentPreview.podcast)
            }
            .padding()
        }
    }
    .environment(\.dynamicTypeSize, .accessibility3)
}
#endif
