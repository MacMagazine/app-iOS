import FeedLibrary
import SwiftUI

struct PostActionsView: View {
    @Environment(\.dismiss) private var dismiss

    /// Matches the space the close button takes at the top, so the buttons sit in the middle of the screen.
    @State private var centeringMargin: CGFloat = 0

    let post: FeedDB
    let favoriteAction: () -> Void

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
            }
            .buttonStyle(.glass)
            .padding(.bottom, centeringMargin)
        }
        .defaultScrollAnchor(.center, for: .alignment)
        .onGeometryChange(for: CGFloat.self) { geometry in
            max(0, geometry.safeAreaInsets.top - geometry.safeAreaInsets.bottom)
        } action: { margin in
            centeringMargin = margin
        }
    }

    private func label(_ title: String, systemImage: String) -> some View {
        Label(title, systemImage: systemImage)
            .frame(maxWidth: .infinity)
    }
}

#if DEBUG
#Preview {
    PostActionsView(post: .previewItem, favoriteAction: {})
}
#endif
