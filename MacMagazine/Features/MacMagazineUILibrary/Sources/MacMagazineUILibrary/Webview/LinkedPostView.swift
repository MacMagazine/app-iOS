import SwiftUI

struct LinkedPostView: View {
    @Environment(\.linkedPostFavorites) private var favorites

    @State private var isShowingFavoriteError = false

    let url: URL
    let dismissAction: (() -> Void)?

    var body: some View {
        MMWebView(url: url.absoluteString, dismissAction: dismissAction)
            .toolbar(favourite: favoriteView, share: shareView)
            .toolbar {
                if let dismissAction {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button(action: dismissAction) {
                            Image(systemName: "xmark")
                        }
                        .tint(.primary)
                        .accessibilityLabel("Fechar")
                    }
                }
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
        if let favorites, let isFavorite = favorites.isFavorite(url) {
            FavoriteButton(favorite: isFavorite) {
                Task {
                    do {
                        try await favorites.toggleFavorite(url)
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
            title: favorites?.title(for: url) ?? "",
            url: url.absoluteString
        )?
        .opticallyCentered()
        .minimumTouchTarget()
    }
}
