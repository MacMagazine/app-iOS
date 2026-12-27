import FeedLibrary
import SwiftUI

struct FeedDetailView: View {

    // MARK: - Properties

    let post: FeedDB

    @State private var blocks: [PostBlock]

    // MARK: - Init

    init(post: FeedDB) {
        self.post = post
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
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, 8)
        }
        .navigationTitle("Notícia")
        .navigationBarTitleDisplayMode(.inline)
        .userActivity(ReadingActivity.type, element: ReadingActivity.webpageURL(for: post.link)) { url, activity in
            activity.title = post.title
            activity.webpageURL = url
            activity.isEligibleForHandoff = true
        }
    }

    // MARK: - Header

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(post.title)
                .font(.title3)
                .bold()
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
    FeedDetailView(post: .previewItem)
}
#endif
