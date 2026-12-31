import MacMagazineAnalytics
import MacMagazineLibrary
import SwiftUI

struct LeadingImageCard: View {
    @MainActor
    private enum CardMetrics {
        static var thumbnail: CGFloat { 100 * ContentScale.factor }
        static let padding: CGFloat = 10
        static let innerRadius: CGFloat = 8
        static let outerRadius: CGFloat = innerRadius + padding
    }

    @EnvironmentObject private var analytics: AnalyticsManager
    @Environment(\.dynamicTypeSize) private var typeSize
    @Namespace var namespace

    let data: CardContent

    @State private var cardWidth: CGFloat = .zero

    private var density: CardDensity { .from(width: ContentScale.layoutWidth(for: cardWidth)) }

    init(data: CardContent) {
        self.data = data
    }

    var body: some View {
        content
            .background(.background)
            .clipShape(RoundedRectangle(cornerRadius: CardMetrics.outerRadius, style: .continuous))
            .contentWidth { value in
                cardWidth = value
            }
    }
}

// MARK: - Card -

private extension LeadingImageCard {
    @ViewBuilder
    var content: some View {
        let layout = typeSize.usesPrimaryCardLayout
            ? AnyLayout(HStackLayout(alignment: .top, spacing: 12))
            : AnyLayout(VStackLayout(alignment: .leading, spacing: 12))

        layout {
            thumbnail
            metadataContent
        }
        .padding(CardMetrics.padding)
    }
}

// MARK: - Thumbnail -

private extension LeadingImageCard {
    /// Beside a highlight, the grid stretches this card to the height of the row, and the image has to follow it.
    @ViewBuilder
    var thumbnail: some View {
        if let artworkUrl = URL(string: data.artworkUrl) {
            Group {
                if typeSize.usesPrimaryCardLayout {
                    Color.clear
                        .frame(width: CardMetrics.thumbnail)
                        .frame(
                            minHeight: CardMetrics.thumbnail,
                            idealHeight: CardMetrics.thumbnail,
                            maxHeight: .infinity
                        )
                        .overlay {
                            RetryingAsyncImage(url: artworkUrl, contentMode: .fill)
                        }
                } else {
                    RetryingAsyncImage(url: artworkUrl, contentMode: .fill)
                        .frame(height: 180)
                        .frame(maxWidth: .infinity)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: CardMetrics.innerRadius, style: .continuous))
            .accessibilityHidden(true)
        }
    }
}

// MARK: - Content block -

private extension LeadingImageCard {
    var metadataContent: some View {
        VStack(alignment: .leading, spacing: 6) {
            titleRow
            let detailsLayout = typeSize.usesPrimaryCardLayout
                ? AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: MetadataContent.groupSpacing))
                : AnyLayout(VStackLayout(alignment: .leading, spacing: 6))

            detailsLayout {
                dateRow
                authorRow
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    var titleRow: some View {
        HStack(alignment: .top, spacing: 0) {
            title

            Spacer(minLength: 4)

            MenuButton(data: data)
        }
    }

    /// The limited title only defines the height the card asks for. When the grid makes the card taller,
    /// the visible title uses all of that height instead of being cut at the limit.
    var title: some View {
        titleHeight
            .hidden()
            .frame(maxHeight: .infinity, alignment: .top)
            .overlay(alignment: .topLeading) {
                Text(data.title)
                    .foregroundStyle(.primary)
            }
            .font(density.titleFont.contentScaled)
            .multilineTextAlignment(.leading)
    }

    @ViewBuilder
    var titleHeight: some View {
        if data.titleLines > 0 && typeSize.usesPrimaryCardLayout {
            Text(data.title).lineLimit(data.titleLines, reservesSpace: true)
        } else {
            Text(data.title)
        }
    }

    var dateRow: some View {
        MetadataContent(
            image: "calendar",
            text: data.pubDate.toTimeAgoDisplay(showTime: true)
        )
        .foregroundStyle(.primary.opacity(0.9))
        .font(.caption2.contentScaled)
    }

    @ViewBuilder
    var authorRow: some View {
        if let authorName = data.author, !authorName.isEmpty {
            MetadataContent(
                image: "person.fill",
                text: authorName
            )
            .foregroundStyle(.primary.opacity(0.9))
            .font(.caption2.contentScaled)
        } else {
            EmptyView()
        }
    }
}
