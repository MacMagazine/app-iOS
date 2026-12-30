import SwiftData
import SwiftUI

/// Article page with favorite and share buttons for a post known only by its link.
public struct LinkedPostView: View {
    @Environment(\.linkedPosts) private var linkedPosts

    @State private var isMarkedAsRead = false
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
            .favoritePostCommand(
                isOn: linkedPosts?.isFavorite(url) == true,
                isAvailable: linkedPosts?.isFavorite(url) != nil,
                toggle: toggleFavorite
            )
            .task {
                markAsRead()
            }
            .onReceive(
                NotificationCenter.default.publisher(for: ModelContext.didSave).receive(on: RunLoop.main)
            ) { _ in
                markAsRead()
            }
            .alert("Não foi possível favoritar o post.", isPresented: $isShowingFavoriteError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Verifique sua conexão e tente novamente.")
            }
    }
}

// MARK: - Read mark

private extension LinkedPostView {
    /// A post opened from a notification may reach the device only after the feed is refreshed, so
    /// this is tried again on every save until the post is there.
    func markAsRead() {
        guard !isMarkedAsRead, let linkedPosts else { return }
        isMarkedAsRead = linkedPosts.markAsRead(url)
    }
}

// MARK: - Toolbar

private extension LinkedPostView {
    func toggleFavorite() {
        guard let linkedPosts else { return }
        Task {
            do {
                try await linkedPosts.toggleFavorite(url)
            } catch {
                isShowingFavoriteError = true
            }
        }
    }

    @ViewBuilder
    var favoriteView: some View {
        if let isFavorite = linkedPosts?.isFavorite(url) {
            FavoriteButton(favorite: isFavorite, action: toggleFavorite)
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
