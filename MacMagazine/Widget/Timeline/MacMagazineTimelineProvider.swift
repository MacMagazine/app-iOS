import FeedLibrary
import os
import StorageLibrary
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
            let cached = Self.cache(for: family).load()
            Self.logger.info("\(family.description, privacy: .public): preview with \(cached.count) cached posts")
            return WidgetEntry(
                date: Date(),
                posts: cached.isEmpty ? placeholder(in: context).posts : cached,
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
        await withTaskGroup(of: [WidgetData]?.self) { group in
            group.addTask { @MainActor in
                try? await viewModel.getWidgetData(limit: limit)
            }
            group.addTask {
                try? await Task.sleep(for: Self.feedDeadline)
                return nil
            }
            let first = await group.next()
            group.cancelAll()
            return first.flatMap { $0 } ?? []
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
