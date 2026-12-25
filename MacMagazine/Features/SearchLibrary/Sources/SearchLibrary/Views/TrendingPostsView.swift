import AnalyticsLibrary
import FeedLibrary
import MacMagazineLibrary
import MacMagazineUILibrary
import NewsLibrary
import SwiftData
import SwiftUI
import UIComponentsLibrary

struct TrendingPostsView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var analytics: AnalyticsManager
    @Query private var storedPosts: [FeedDB]

    let posts: [TrendingPost]
    let fieldInsets: SearchFieldInsets
    let onSelect: (TrendingPost) -> Void

    init(
        posts: [TrendingPost],
        fieldInsets: SearchFieldInsets,
        onSelect: @escaping (TrendingPost) -> Void
    ) {
        self.posts = posts
        self.fieldInsets = fieldInsets
        self.onSelect = onSelect

        let ids = posts.map(\.postId)
        _storedPosts = Query(filter: #Predicate<FeedDB> { ids.contains($0.postId) })
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Tendências da semana")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
                .padding(.leading, fieldInsets.leading - 2)

            VStack(spacing: 20) {
                ForEach(posts) { post in
                    card(for: post)
                }
            }
            .padding(.leading, fieldInsets.leading)
            .padding(.trailing, fieldInsets.trailing)
        }
    }
}

// MARK: - Cards

private extension TrendingPostsView {
    func card(for post: TrendingPost) -> some View {
        let data = cardContent(for: post)

        return NewsCard(data: data) {
            post.storedFeed(in: modelContext).markAsRead()
            try? modelContext.save()
            onSelect(post)
        }
        .cardAccessibility(
            data: data,
            hint: "Duplo toque para abrir a notícia."
        )
    }

    func cardContent(for post: TrendingPost) -> CardContent {
        let stored = storedPosts.first { $0.postId == post.postId }

        return CardContent(
            type: .news(categories: [], style: .leadingImage),
            analytics: analytics,
            title: post.title,
            pubDate: post.pubDate,
            author: post.author,
            artworkUrl: post.artworkURL,
            urlToShare: post.link,
            favorite: stored?.favorite ?? false,
            read: stored?.read ?? false,
            favoriteAction: {
                post.storedFeed(in: modelContext).toggleFavorite()
                try? modelContext.save()
                analytics.track(.buttonTap(
                    buttonId: AnalyticsConstants.ButtonID.newsFavorite.id,
                    screen: AnalyticsConstants.Screen.search.name
                ))
            },
            readAction: {
                post.storedFeed(in: modelContext).toggleRead()
                try? modelContext.save()
            }
        )
    }
}
