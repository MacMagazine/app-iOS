import MacMagazineLibrary
import SwiftUI

/// Grid of videos or podcasts, with the message that takes its place when there is nothing to show.
public struct CollectionView<Content: View>: View {
    @State private var width = CGFloat.zero
    @Binding private var scrollPosition: ScrollPosition

    private let status: ListStatus
    private let content: () -> Content
    private let retryAction: (() -> Void)?

    public init(
        status: ListStatus,
        scrollPosition: Binding<ScrollPosition>,
        @ViewBuilder content: @escaping () -> Content,
        retryAction: (() -> Void)? = nil
    ) {
        self.status = status
        self.content = content
        self.retryAction = retryAction
        _scrollPosition = scrollPosition
    }

    public var body: some View {
        VStack {
            ListStatusView(status: status, retryAction: retryAction)

            ScrollView {
                LazyVGrid(columns: MediaGridLayout.columns(for: width), spacing: MediaGridLayout.spacing) {
                    content()
                }
                .padding(.horizontal)
            }
            .scrollPosition($scrollPosition)
        }
        .contentWidth { width = $0 }
    }
}
