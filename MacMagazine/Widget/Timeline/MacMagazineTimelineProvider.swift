import FeedLibrary
import MacMagazineLibrary
import os
import SwiftUI
import WidgetKit

@MainActor
struct MacMagazineTimelineProvider: AppIntentTimelineProvider {
    let viewModel = FeedViewModel(
        storage: Database(models: [], inMemory: true)
    )

    func placeholder(in context: Context) -> WidgetEntry {
        WidgetEntry(date: Date(), posts: [.placeholder, .placeholder, .placeholder])
    }

    func snapshot(for configuration: MacMagazineWidgetIntent, in context: Context) async -> WidgetEntry {
        let family = context.family
        Self.logger.info("\(family.description, privacy: .public): getSnapshot, isPreview \(context.isPreview)")
        if context.isPreview {
            let posts = await previewPosts(family: family, displaySize: context.displaySize, imagePosition: configuration.imagePosition)
            return WidgetEntry(
                date: Date(),
                posts: posts.isEmpty ? placeholder(in: context).posts : posts,
                imagePosition: configuration.imagePosition
            )
        }
        let content = await getWidgetContent(family: family, displaySize: context.displaySize, imagePosition: configuration.imagePosition)
        return WidgetEntry(date: Date(), posts: content.posts, imagePosition: configuration.imagePosition)
    }

    func timeline(for configuration: MacMagazineWidgetIntent, in context: Context) async -> Timeline<WidgetEntry> {
        let family = context.family
        let content = await getWidgetContent(family: family, displaySize: context.displaySize, imagePosition: configuration.imagePosition)
        let now = Date()
        let nextUpdate = WidgetRefreshSchedule.nextRefresh(after: now, succeeded: content.succeeded)
        let entries = [WidgetEntry(date: now, posts: content.posts, imagePosition: configuration.imagePosition)]
        Self.logger.info("""
        \(family.description, privacy: .public): timeline with \(entries.count) entries, \
        succeeded \(content.succeeded), next reload \(nextUpdate.description, privacy: .public)
        """)
        return Timeline(entries: entries, policy: .after(nextUpdate))
    }
}

private extension MacMagazineTimelineProvider {
    static let feedDeadline: Duration = .seconds(15)
    static let previewDeadline: Duration = .seconds(4)
    static let previewMaxAge: TimeInterval = 5 * 60
    static let previewRetryInterval: TimeInterval = 60
    static var nextPreviewFetch = Date.distantPast
    static let imageTimeout: TimeInterval = 10
    static let pixelScale: CGFloat = 3
    nonisolated static let maxPixelCount = 340_000
    nonisolated static let logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "com.brit.macmagazine.widget",
        category: "WidgetTimeline"
    )

    static func cache(for family: WidgetFamily) -> WidgetPostsCache {
        WidgetPostsCache(fileURL: URL.cachesDirectory.appending(path: "widget-posts-\(family.description).json"))
    }

    /// The gallery asks for every family in one batch, one after the other, and shows none until the last is ready.
    /// A slow connection therefore pauses the fetches, so the remaining families answer from the cache at once.
    func previewPosts(family: WidgetFamily, displaySize: CGSize, imagePosition: WidgetImagePosition) async -> [WidgetData] {
        let cache = Self.cache(for: family)
        let now = Date()
        guard !cache.isFresh(at: now, maxAge: Self.previewMaxAge), now >= Self.nextPreviewFetch else {
            Self.logger.info("\(family.description, privacy: .public): preview from cache")
            return cache.load()
        }

        let content = await withDeadline(Self.previewDeadline) {
            await getWidgetContent(family: family, displaySize: displaySize, imagePosition: imagePosition)
        }
        guard let content, content.succeeded else {
            Self.nextPreviewFetch = Date().addingTimeInterval(Self.previewRetryInterval)
            Self.logger.error("\(family.description, privacy: .public): preview fetch failed, using the cache")
            return cache.load()
        }
        return content.posts
    }

    func getWidgetContent(
        family: WidgetFamily,
        displaySize: CGSize,
        imagePosition: WidgetImagePosition
    ) async -> (posts: [WidgetData], succeeded: Bool) {
        let hidesImages = imagePosition == .hidden
        let cache = Self.cache(for: family)

        let fetchedData = await fetchWithDeadline(limit: postLimit(for: family, hidesImages: hidesImages))
        guard !fetchedData.isEmpty else {
            let cached = cache.load()
            Self.logger.error("\(family.description, privacy: .public): fetch empty, using \(cached.count) cached posts")
            return (cached, false)
        }
        let newest = fetchedData.first
        Self.logger.info("""
        \(family.description, privacy: .public): fetched \(fetchedData.count) posts, \
        newest \(newest?.postId ?? "-", privacy: .public) at \(newest?.pubDate.description ?? "-", privacy: .public)
        """)

        let posts = await withImages(
            fetchedData,
            count: hidesImages ? 0 : imageCount(for: family),
            targetPixelSize: targetPixelSize(for: family, displaySize: displaySize)
        )
        if !hidesImages { try? cache.save(posts) }
        return (posts, true)
    }

    func fetchWithDeadline(limit: Int) async -> [WidgetData] {
        let posts = await withDeadline(Self.feedDeadline) {
            try? await viewModel.getWidgetData(limit: limit)
        }
        return posts.flatMap { $0 } ?? []
    }

    func withDeadline<Value: Sendable>(
        _ deadline: Duration,
        operation: @escaping @MainActor @Sendable () async -> Value
    ) async -> Value? {
        await withTaskGroup(of: Value?.self) { group in
            group.addTask { await operation() }
            group.addTask {
                try? await Task.sleep(for: deadline)
                return nil
            }
            let first = await group.next()
            group.cancelAll()
            return first.flatMap { $0 }
        }
    }

    func withImages(_ posts: [WidgetData], count: Int, targetPixelSize: Int) async -> [WidgetData] {
        let images = await withTaskGroup(of: (Int, Data?).self) { group in
            for (index, post) in posts.prefix(count).enumerated() {
                let thumbnail = post.thumbnail
                group.addTask {
                    (index, await Self.downscaledImage(from: thumbnail, targetPixelSize: targetPixelSize))
                }
            }
            var images = [Int: Data]()
            for await (index, data) in group {
                images[index] = data
            }
            return images
        }

        return posts.enumerated().map { index, data in
            WidgetData(
                postId: data.postId,
                title: data.title,
                thumbnail: data.thumbnail,
                pubDate: data.pubDate,
                link: data.link,
                imageData: images[index]
            )
        }
    }

    nonisolated static func downscaledImage(from thumbnail: String, targetPixelSize: Int) async -> Data? {
        guard let thumbnailUrl = URL(string: thumbnail) else { return nil }
        let request = await URLRequest(url: thumbnailUrl, timeoutInterval: imageTimeout)
        guard let (image, _) = try? await URLSession.shared.data(for: request) else { return nil }
        return WidgetImageDownscaler.downscale(image, targetPixelSize: targetPixelSize, maxPixelCount: maxPixelCount)
    }

    func imageCount(for family: WidgetFamily) -> Int {
        switch family {
        case .systemSmall, .accessoryRectangular, .accessoryInline: 1
        case .systemMedium: 2
        case .systemLarge: 3
        case .systemExtraLargePortrait: 5
        default: 1
        }
    }

    func postLimit(for family: WidgetFamily, hidesImages: Bool) -> Int {
        max(WidgetView.quantity(for: family, hidesImages: hidesImages), 3)
    }

    func targetPixelSize(for family: WidgetFamily, displaySize: CGSize) -> Int {
        switch family {
        case .systemMedium: Int(40 * Self.pixelScale)
        case .systemLarge, .systemExtraLargePortrait: Int(60 * Self.pixelScale)
        default: Int(max(displaySize.width, displaySize.height) * Self.pixelScale)
        }
    }
}
