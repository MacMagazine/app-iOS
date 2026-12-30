import AnalyticsLibrary
import MacMagazineLibrary
import SwiftUI
import UIComponentsLibrary
import UtilityLibrary

@MainActor
public struct GlassCardView: View {
    @EnvironmentObject private var analytics: AnalyticsManager
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dynamicTypeSize) private var typeSize
    @Namespace var namespace

    let data: CardContent

    @State private var cardWidth: CGFloat = .zero
    @State private var cardSize: CGSize = .zero
    @State private var artwork: UIImage?
    @State private var isOverDarkArtwork = false

    private var density: CardDensity { .from(width: ContentScale.layoutWidth(for: cardWidth)) }
    private let statisticsSpacing: CGFloat = 14

    public init(data: CardContent) {
        self.data = data
    }

    public var body: some View {
        ZStack(alignment: .topTrailing) {
            content
            MenuButton(data: data, usesDarkGlass: isOverDarkArtwork && colorScheme == .light)
                .padding([.top, .trailing], MenuMetrics.margin)
        }
        .overlay(alignment: .bottom) { progressBar }
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .contentWidth { value in
            cardWidth = value
        }
        .onGeometryChange(for: CGSize.self) { proxy in
            proxy.size
        } action: { size in
            cardSize = size
        }
        .task(id: ArtworkSample(artwork: artwork, cardSize: cardSize)) {
            await updateMenuTone()
        }
    }
}

// MARK: - Menu over the artwork -

private extension GlassCardView {
    enum MenuMetrics {
        static let side: CGFloat = 44
        static let margin: CGFloat = 10
    }

    struct ArtworkSample: Equatable {
        let artwork: UIImage?
        let cardSize: CGSize
    }

    func updateMenuTone() async {
        guard let artwork, cardSize != .zero else { return }
        let menu = CGRect(
            x: cardSize.width - MenuMetrics.margin - MenuMetrics.side,
            y: MenuMetrics.margin,
            width: MenuMetrics.side,
            height: MenuMetrics.side
        )
        let isDark = await ArtworkTone.isDark(artwork, behind: menu, in: cardSize)
        guard !Task.isCancelled else { return }
        isOverDarkArtwork = isDark
    }
}

// MARK: - Card (thumbnail + metadata) -

private extension GlassCardView {
    @ViewBuilder
    var content: some View {
        if let artworkUrl = URL(string: data.artworkUrl) {
            ZStack(alignment: .bottom) {
                thumbnail(artworkUrl).accessibilityHidden(true)
                metadataContent.background(gradientOverlay)
            }
        } else {
            metadataContent.background(fallbackBackground)
        }
    }

    var fallbackBackground: LinearGradient {
        LinearGradient(
            gradient: Gradient(stops: [
                .init(color: .black.opacity(0.40), location: 0.0),
                .init(color: .black.opacity(0.85), location: 1.0)
            ]),
            startPoint: .top,
            endPoint: .bottom
        )
    }

    var gradientOverlay: LinearGradient {
        LinearGradient(
            gradient: Gradient(stops: [
                .init(color: .black.opacity(0.0), location: 0.0),
                .init(color: .black.opacity(0.60), location: 0.4),
                .init(color: .black.opacity(0.95), location: 1.0)
            ]),
            startPoint: .top,
            endPoint: .bottom
        )
    }
}

// MARK: - Thumbnail -

private extension GlassCardView {
    @ViewBuilder
    func thumbnail(_ imageUrl: URL) -> some View {
        if let ratio = data.aspectRatio {
            GeometryReader { geo in
                RetryingAsyncImage(url: imageUrl, contentMode: .fill) { artwork = $0 }
                    .frame(height: geo.size.width / ratio)
                    .cornerRadius(12)
            }
            .aspectRatio(ratio, contentMode: .fit)
        } else {
            GeometryReader { geo in
                RetryingAsyncImage(url: imageUrl, contentMode: .fill) { artwork = $0 }
                    .frame(width: geo.size.width, height: geo.size.height)
            }
        }
    }
}

// MARK: - Playback progress -

private extension GlassCardView {
    @ViewBuilder
    var progressBar: some View {
        if let progress = data.playbackProgress {
            PlaybackProgressBar(progress: progress)
        }
    }
}

// MARK: - Content block -

private extension GlassCardView {
    var metadataContent: some View {
        VStack(alignment: .leading, spacing: 6) {
            titleRow
            detailsRow
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .padding(.top, density == .compact ? 20 : 30)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    var titleRow: some View {
        let style = data.type.categories.mostRelevant.style
        Text(data.title)
            .font(density.titleFont(style: style, isHeader: data.type.style == .header).contentScaled)
            .fontWeight(style == .highlight ? .bold : .regular)
            .multilineTextAlignment(.leading)
            .if(data.titleLines > 0) { view in
                // The highlight card grows at accessibility sizes, so its title can use the extra room.
                view.lineLimit(density.titleLineLimit(style: style) + (style == .highlight && typeSize.isAccessibilitySize ? 2 : 0))
            }
            .foregroundStyle(.white)
    }

    @ViewBuilder
    var detailsRow: some View {
        if data.type.views == nil ||
           data.type.likes == nil {
            dateDurationRow
        } else {
            dateStatsDurationRow
        }
    }

    @ViewBuilder
    var dateDurationRow: some View {
        let layout: AnyLayout = switch typeSize {
        case .accessibility3...:
            AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
        default:
            AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 8))
        }

        layout {
            dateRow
            authorRow
            // Stacked vertically, a spacer would take the height the title needs.
            if typeSize < .accessibility3 {
                Spacer(minLength: 0)
            }
            duration
        }
        .font(.caption2.contentScaled)
    }

    @ViewBuilder
    var dateStatsDurationRow: some View {
        let layout: AnyLayout = switch typeSize {
        case .xLarge...:
            AnyLayout(HStackLayout(alignment: .bottom, spacing: 8))
        default:
            AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 8))
        }

        let innerLayout: AnyLayout = switch typeSize {
        case .xLarge...:
            AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
        default:
            AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: statisticsSpacing))
        }

        layout {
            innerLayout {
                dateRow
                statistics
            }
            Spacer(minLength: 4)
            duration
        }
        .font(.caption2.contentScaled)
        .labelIconToTitleSpacing(4)
    }

    var dateRow: some View {
        MetadataContent(
            image: "calendar",
            text: data.pubDate.toTimeAgoDisplay(showTime: false)
        )
        .foregroundStyle(.white.opacity(0.9))
    }

    @ViewBuilder
    var authorRow: some View {
        if let authorName = data.author, !authorName.isEmpty {
            MetadataContent(
                image: "person.fill",
                text: authorName
            )
            .foregroundStyle(.white.opacity(0.9))
        } else {
            EmptyView()
        }
    }

    @ViewBuilder
    var duration: some View {
        if !data.type.duration.isEmpty {
            MetadataDuration(text: data.type.duration)
                .lineLimit(1)
                .layoutPriority(0)
        }
    }
}

// MARK: - Content block -

private extension GlassCardView {
    @ViewBuilder
    var statistics: some View {
        if let views = data.type.views,
           let likes = data.type.likes {
            HStack(spacing: statisticsSpacing) {
                MetadataContent(image: "chart.bar", text: views)
                MetadataContent(image: "hand.thumbsup", text: likes)
            }
            .foregroundStyle(.white.opacity(0.9))
            .lineLimit(1)
            .layoutPriority(1)
        }
    }
}

#if DEBUG
#Preview {
    ZStack {
        Color.brown.ignoresSafeArea()
        VStack(spacing: 30) {
            GlassCardView(data: ContentPreview.video)
            .padding()

            GlassCardView(data: ContentPreview.podcast)
            .padding()
        }
    }
}
#endif
