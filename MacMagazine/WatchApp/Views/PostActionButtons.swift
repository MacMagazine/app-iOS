import FeedLibrary
import SwiftUI

struct PostActionButtons: View {
    let post: FeedDB
    let favoriteAction: () -> Void

    var body: some View {
        VStack(spacing: 8) {
            if let url = post.linkURL {
                ShareLink(item: url, subject: Text(post.title)) {
                    label("Compartilhar", systemImage: "square.and.arrow.up")
                }
            }

            Button(action: favoriteAction) {
                label(
                    post.favorite ? "Desfavoritar" : "Favoritar",
                    systemImage: post.favorite ? "star.slash" : "star"
                )
            }
        }
        .buttonStyle(.glass)
        .frame(maxWidth: .infinity)
    }

    private func label(_ title: String, systemImage: String) -> some View {
        Label(title, systemImage: systemImage)
            .frame(maxWidth: .infinity)
    }
}
