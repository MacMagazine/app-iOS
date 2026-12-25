import SwiftUI

/// Article page with favorite and share buttons for a post known only by its link.
public struct LinkedPostView: View {
    @Environment(\.linkedPosts) private var linkedPosts

    @State private var isShowingFavoriteError = false

    private let url: URL
    private let title: String?

    public init(url: URL, title: String? = nil) {
        self.url = url
        self.title = title
    }

    public var body: some View {
        MMWebView(url: url.absoluteString)
            .toolbar(favourite: favoriteView, share: shareView)
            .task {
                linkedPosts?.markAsRead(url)
            }
            .alert("Não foi possível favoritar o post.", isPresented: $isShowingFavoriteError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Verifique sua conexão e tente novamente.")
            }
    }
}

// MARK: - Toolbar

private extension LinkedPostView {
    @ViewBuilder
    var favoriteView: some View {
        if let linkedPosts, let isFavorite = linkedPosts.isFavorite(url) {
            FavoriteButton(favorite: isFavorite) {
                Task {
                    do {
                        try await linkedPosts.toggleFavorite(url)
                    } catch {
                        isShowingFavoriteError = true
                    }
                }
            }
            .minimumTouchTarget()
        }
    }

    @ViewBuilder
    var shareView: some View {
        ShareButton(
            title: title ?? linkedPosts?.title(for: url) ?? "",
            url: url.absoluteString
        )?
        .opticallyCentered()
        .minimumTouchTarget()
    }
}
