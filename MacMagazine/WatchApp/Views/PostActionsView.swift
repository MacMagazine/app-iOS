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
            PostActionButtons(post: post) {
                favoriteAction()
                dismiss()
            }
            .padding(.bottom, centeringMargin)
        }
        .defaultScrollAnchor(.center, for: .alignment)
        .onGeometryChange(for: CGFloat.self) { geometry in
            max(0, geometry.safeAreaInsets.top - geometry.safeAreaInsets.bottom)
        } action: { margin in
            centeringMargin = margin
        }
    }
}

#if DEBUG
#Preview {
    PostActionsView(post: .previewItem, favoriteAction: {})
}
#endif
