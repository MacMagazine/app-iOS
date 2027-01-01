import FeedLibrary
import Foundation
import MacMagazineLibrary
import SwiftData
import WatchKit
import WidgetKit

@MainActor
@Observable
final class FeedMainViewModel {

    // MARK: - Published

    private(set) var status: FeedViewModel.Status = .loading
    var selectedIndex: Int = 0
    var postForActions: FeedDB?
    var selectedPostForDetail: FeedDB?
    private(set) var isRefreshing: Bool = false
    private(set) var isLoadingMore: Bool = false
    private(set) var hasFailedLoadingMore: Bool = false
    private(set) var oldestLoadedDate: Date?
    private(set) var scrollToTopCount: Int = 0

    // MARK: - Private

    private let feedViewModel: FeedViewModel
    private var pendingPostId: String?
    var pendingPushLink: String?
    @ObservationIgnored var lastTouch: Date = .distantPast
    private var lastPage: Int = 1
    private var lastRefresh: Date = .distantPast
    private var readingActivity: NSUserActivity?

    private static let postsToLoadMore = 5
    private static let handoffDelay: Duration = .milliseconds(500)
    private static let maximumReadingInterval: TimeInterval = 30 * 60

    // MARK: - Init

    init(feedViewModel: FeedViewModel) {
        self.feedViewModel = feedViewModel
        status = feedViewModel.status
    }

    // MARK: - Public API

    /// - Parameter minimumDuration: Keeps the indicator visible long enough to be noticed when someone asks to refresh.
    func refresh(modelContext: ModelContext, minimumDuration: Duration = .zero) async {
        guard !isRefreshing, !isLoadingMore else { return }
        isRefreshing = true
        defer { isRefreshing = false }
        async let minimumTime: Void? = try? Task.sleep(for: minimumDuration)

        let openPost = selectedPostForDetail ?? postForActions
        let feed = try? await feedViewModel.getWatchFeed(keeping: openPost?.postId)
        status = feedViewModel.status

        if let oldestDate = feed?.map(\.pubDate).min() {
            if lastPage > 1 { scrollToTopCount += 1 }
            oldestLoadedDate = oldestDate
            lastPage = 1
            lastRefresh = .now
            hasFailedLoadingMore = false
        }

        resolvePendingDeepLinks(modelContext: modelContext)

        WidgetCenter.shared.reloadAllTimelines()
        _ = await minimumTime
    }

    /// Refreshing goes back to the first page, so it waits while someone is further down the list.
    func refreshOnReturn(modelContext: ModelContext) async {
        let isReadingOlderPosts = lastPage > 1 && Date.now.timeIntervalSince(lastRefresh) < Self.maximumReadingInterval
        guard !isReadingOlderPosts else { return }
        await refresh(modelContext: modelContext)
    }

    func loadMoreIfNeeded(index: Int, total: Int) async {
        guard index >= total - Self.postsToLoadMore, !hasFailedLoadingMore else { return }
        await loadMore()
    }

    func loadMore() async {
        guard !isLoadingMore, !isRefreshing, oldestLoadedDate != nil else { return }
        isLoadingMore = true
        hasFailedLoadingMore = false
        defer { isLoadingMore = false }

        do {
            let page = lastPage + 1
            let feed = try await feedViewModel.getWatchFeed(page: page)
            lastPage = page
            oldestLoadedDate = ([oldestLoadedDate] + feed.map(\.pubDate)).compactMap(\.self).min()
        } catch {
            hasFailedLoadingMore = true
        }
    }

    func toggleFavorite(_ post: FeedDB, modelContext: ModelContext) {
        post.toggleFavorite()
        try? modelContext.save()
    }

    /// Offers the post to the iPhone in place of the previous one, once the list stops on it.
    ///
    /// The `userActivity` view modifier isn't enough: it keeps offering the last post opened.
    func offerHandoff(of post: FeedDB?) async {
        try? await Task.sleep(for: Self.handoffDelay)
        guard !Task.isCancelled else { return }

        readingActivity?.invalidate()
        readingActivity = nil
        guard let post, let url = ReadingActivity.webpageURL(for: post.link) else { return }

        let activity = NSUserActivity(activityType: ReadingActivity.type)
        activity.title = post.title
        activity.webpageURL = url
        activity.isEligibleForHandoff = true
        activity.becomeCurrent()
        readingActivity = activity
    }

    // MARK: - Index / Helpers

    func computeSelectedIndexByMidY(items: [FeedDB], positions: [String: CGPoint]) -> Int {
        guard !items.isEmpty else { return 0 }

        let screenMidY = WKInterfaceDevice.current().screenBounds.midY

        var bestIndex = 0
        var bestDistance = CGFloat.greatestFiniteMagnitude

        for (index, item) in items.enumerated() {
            guard let point = positions[item.postId] else { continue }
            let distance = abs(point.y - screenMidY)

            if distance < bestDistance {
                bestDistance = distance
                bestIndex = index
            }
        }

        return bestIndex
    }

    func openPost(withId postId: String, modelContext: ModelContext) {
        let predicate = #Predicate<FeedDB> { $0.postId == postId }
        let descriptor = FetchDescriptor<FeedDB>(predicate: predicate)

        if let post = try? modelContext.fetch(descriptor).first {
            selectedPostForDetail = post
            pendingPostId = nil
        } else {
            pendingPostId = postId
        }
    }

    func openPost(withLink link: String, modelContext: ModelContext) {
        let predicate = #Predicate<FeedDB> { $0.link == link }
        let descriptor = FetchDescriptor<FeedDB>(predicate: predicate)

        if let post = try? modelContext.fetch(descriptor).first {
            selectedPostForDetail = post
            pendingPushLink = nil
        } else {
            pendingPushLink = link
        }
    }

    // MARK: - Deep Link Resolution

    private func resolvePendingDeepLinks(modelContext: ModelContext) {
        if let postId = pendingPostId {
            openPost(withId: postId, modelContext: modelContext)
        }
        if let link = pendingPushLink {
            openPost(withLink: link, modelContext: modelContext)
        }
    }
}

#if DEBUG
extension FeedMainViewModel {
    @MainActor
    func setStatusForPreview(_ status: FeedViewModel.Status) {
        self.status = status
    }
}
#endif
