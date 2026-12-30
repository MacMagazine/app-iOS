import Foundation

/// Where a post is in a list shown in pages of ten dots, starting over at every page.
public struct FeedPagePosition: Equatable, Sendable {
    public static let postsPerPage = 10

    public let page: Int
    public let dotIndex: Int
    public let dotCount: Int

    public init(index: Int, total: Int) {
        let index = min(max(index, 0), max(total - 1, 0))
        let firstIndex = index / Self.postsPerPage * Self.postsPerPage

        page = index / Self.postsPerPage + 1
        dotIndex = index - firstIndex
        dotCount = min(Self.postsPerPage, max(total - firstIndex, 0))
    }
}
