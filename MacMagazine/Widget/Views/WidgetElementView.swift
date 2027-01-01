import FeedLibrary
import MacMagazineLibrary
import SwiftUI
import UIKit
import WidgetKit

struct WidgetElementView: View {
    @Environment(\.widgetFamily) var widgetFamily
    @Environment(\.redactionReasons) var redactionReasons
    @Environment(\.widgetRenderingMode) var renderingMode

    let post: WidgetData
    var imagePosition: WidgetImagePosition = .trailing

    @ViewBuilder
    var body: some View {
        switch widgetFamily {
        case .systemSmall:
            smallWidget
                .widgetAccessibility(url: post.url, lastPostTitle: post.title)
        case .accessoryInline:
            accessoryInlineWidget
                .widgetAccessibility(url: post.url, lastPostTitle: post.title)
        case .accessoryRectangular:
            accessoryRectangularWidget
                .widgetAccessibility(url: post.url, lastPostTitle: post.title)
        default:
            Link(destination: post.url) { content }
                .widgetAccessibility(url: nil, lastPostTitle: post.title)
        }
    }
}

private extension WidgetElementView {
    var accessoryInlineWidget: some View {
        Text("MM \(post.title)").widgetURL(post.url)
    }

    var accessoryRectangularWidget: some View {
        HStack(spacing: 5) {
            VStack {
                Image("logo_white")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 24, height: 24)
                Spacer(minLength: 0)
            }
            VStack(spacing: 0) {
                Text(post.title)
                    .font(.contentTitle(.headline))
                    .widgetURL(post.url)
                Spacer(minLength: 0)
            }
        }
        .containerBackground(Color.clear, for: .widget)
    }
}

private extension WidgetElementView {
    var dateAndTitle: some View {
        VStack(spacing: 4) {
            if widgetFamily.showsPostDate {
                HStack {
                    Text(post.pubDate.toWidgetDisplay())
                        .font(.caption2)
                        .lineLimit(1)
                    Spacer(minLength: 0)
                }
            }
            HStack {
                Text(post.title)
                    .font(.contentTitle(.callout))
                    .multilineTextAlignment(.leading)
                    .lineLimit(3)
                Spacer(minLength: 0)
            }
        }
    }

    var image: Image {
        guard let imageData = post.imageData,
              let uiImage = UIImage(data: imageData) else {
            return Image("logo_white")
        }
        return Image(uiImage: uiImage)
    }

    @ViewBuilder
    private var imageForRenderingMode: some View {
        if renderingMode == .accented {
            Color.clear
        } else {
            image.resizable().scaledToFill()
        }
    }

    var smallWidget: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Image(renderingMode == .accented ? "logo_white" : "logo_color")
                    .resizable()
                    .widgetAccentedRenderingMode(.fullColor)
                    .scaledToFit()
                Spacer()
            }
            .frame(height: 20)
            .padding(.top, 14)

            Spacer()

            Text(post.title)
                .font(.contentTitle(.headline))
                .foregroundStyle(.primary)
                .lineLimit(3)

            Text(post.pubDate.toWidgetDisplay())
                .font(.caption2)
                .foregroundStyle(.primary)
                .lineLimit(1)
        }
        .padding(.horizontal, 10)
        .padding(.bottom)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .smallWidgetStyle(image: imagePosition == .hidden ? nil : image)
    }

    var content: some View {
        HStack(spacing: 6) {
            if showsLeadingImage { listImage }
            dateAndTitle
            if showsTrailingImage { listImage }
        }
        .widgetAccentable() // This will be in the accent group in tinted mode
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .ignoresSafeArea()
        .containerBackground(Color.clear, for: .widget)
        .clipped()
    }
}

private extension WidgetElementView {
    var showsImage: Bool {
        renderingMode != .accented && imagePosition != .hidden
    }

    var showsLeadingImage: Bool { showsImage && imagePosition == .leading }

    var showsTrailingImage: Bool { showsImage && imagePosition == .trailing }

    var listImage: some View {
        imageForRenderingMode
            .frame(width: imageSize, height: imageSize)
            .cornerRadius(8)
    }

    var imageSize: CGFloat {
        switch widgetFamily {
        case .systemMedium: 40
        case .systemLarge, .systemExtraLargePortrait: 60
        default: 0
        }
    }
}
