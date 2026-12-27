import FeedLibrary
import SwiftUI

struct PostActionsView: View {
    @Environment(\.dismiss) private var dismiss

    let post: FeedDB
    let favoriteAction: () -> Void
    let refreshAction: () -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: 8) {
                if let url = post.linkURL {
                    ShareLink(item: url, subject: Text(post.title)) {
                        label("Compartilhar", systemImage: "square.and.arrow.up")
                    }
                }

                Button {
                    favoriteAction()
                    dismiss()
                } label: {
                    label(
                        post.favorite ? "Desfavoritar" : "Favoritar",
                        systemImage: post.favorite ? "star.slash" : "star"
                    )
                }

                Button {
                    dismiss()
                    refreshAction()
                } label: {
                    label("Atualizar posts", systemImage: "arrow.clockwise")
                }
            }
            .buttonStyle(.glass)
        }
    }

    private func label(_ title: String, systemImage: String) -> some View {
        Label(title, systemImage: systemImage)
            .frame(maxWidth: .infinity)
    }
}

#if DEBUG
#Preview {
    PostActionsView(post: .previewItem, favoriteAction: {}, refreshAction: {})
}
#endif
