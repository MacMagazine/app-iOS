import FeedLibrary
import MacMagazineLibrary
import SwiftUI
import UIComponentsLibrary
import UtilityLibrary

struct OfferFeedCard: View {
    enum CardMetrics {
        static let shareSize: CGFloat = 44
        /// Room under the title so the share button doesn't cover the details.
        static let titleMinHeight: CGFloat = 40
        static let padding: CGFloat = 12
        static let innerRadius: CGFloat = 8
        static let outerRadius: CGFloat = innerRadius + padding
    }

    @Environment(\.dynamicTypeSize) private var typeSize

    let item: OfferFeedItem

    var body: some View {
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(CardMetrics.padding)
            .background(.background)
            .clipShape(RoundedRectangle(cornerRadius: CardMetrics.outerRadius, style: .continuous))
    }

    @ViewBuilder
    private var content: some View {
        if typeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 12) {
                thumbnail
                text
            }
        } else {
            HStack(alignment: .top, spacing: 12) {
                thumbnail
                text
            }
        }
    }

    @ViewBuilder
    private var thumbnail: some View {
        if let imageURL = item.imageURL {
            CachedAsyncImage(image: imageURL, contentMode: .fit)
                .frame(width: 100, height: 100)
                .clipShape(RoundedRectangle(cornerRadius: CardMetrics.innerRadius, style: .continuous))
                .accessibilityHidden(true)
        }
    }

    private var text: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .top, spacing: 4) {
                Text(item.title)
                    .font(.headline)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                Color.clear
                    .frame(width: CardMetrics.shareSize, height: CardMetrics.titleMinHeight)
                    .accessibilityHidden(true)
            }
            if !item.details.isEmpty {
                Text(item.details)
                    .font(.subheadline)
            }
            Label(item.date.toTimeAgoDisplay(showTime: true), systemImage: "calendar")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .padding(.top, 6)
        }
        .multilineTextAlignment(.leading)
        .foregroundStyle(.primary)
    }
}
