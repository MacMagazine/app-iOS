import FeedLibrary
import MacMagazineLibrary
import SwiftUI

struct FeedDetailView: View {

    // MARK: - Properties

    let post: FeedDB
    let favoriteAction: () -> Void

    @State private var blocks: [PostBlock]

    // MARK: - Init

    init(post: FeedDB, favoriteAction: @escaping () -> Void) {
        self.post = post
        self.favoriteAction = favoriteAction
        _blocks = State(wrappedValue: post.blocks)
    }

    // MARK: - Body

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                header

                if !blocks.isEmpty {
                    Divider()
                    content
                }

                PostActionButtons(post: post, favoriteAction: favoriteAction)
                    .padding(.top, 8)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, 8)
        }
        .navigationTitle("Notícia")
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: - Header

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(post.title)
                .font(.contentTitle(.title3))
                .accessibilityAddTraits(.isHeader)

            Text(post.dateText)
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    // MARK: - Content

    private var content: some View {
        ForEach(Array(blocks.enumerated()), id: \.offset) { _, block in
            PostBlockView(block: block)
        }
    }
}

// MARK: - Preview
#if DEBUG
#Preview {
    FeedDetailView(post: .previewItem, favoriteAction: {})
}
#endif
