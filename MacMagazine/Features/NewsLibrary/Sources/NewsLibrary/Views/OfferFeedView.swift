import AnalyticsLibrary
import FeedLibrary
import MacMagazineLibrary
import MacMagazineUILibrary
import SwiftUI
import UIComponentsLibrary

public struct OfferFeedView: View {
    @Environment(\.openURL) private var openURL

    private let viewModel: OfferFeedViewModel
    @Binding private var scrollPosition: ScrollPosition

    public init(viewModel: OfferFeedViewModel, scrollPosition: Binding<ScrollPosition>) {
        self.viewModel = viewModel
        _scrollPosition = scrollPosition
    }

    public var body: some View {
        CollectionViewWithHeader(
            title: "Feed",
            status: viewModel.status,
            usesDensity: true,
            scrollPosition: $scrollPosition,
            quantity: viewModel.items.count,
            content: {
                ForEach(viewModel.items) { item in
                    Button {
                        openURL(item.link)
                    } label: {
                        OfferFeedCard(item: item)
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint("Duplo toque para abrir a oferta na loja.")
                    .contextMenu {
                        ShareLink(item: item.shareText, subject: Text(item.title))
                    }
                    .overlay(alignment: .topTrailing) {
                        CardShareButton(title: item.title, text: item.shareText)
                            .padding(OfferFeedCard.CardMetrics.padding)
                    }
                    .task {
                        await viewModel.loadMore(after: item)
                    }
                }
            },
            retryAction: {
                Task { await viewModel.load() }
            }
        )
        .refreshable {
            await viewModel.load()
        }
        .task {
            await viewModel.load()
        }
    }
}
