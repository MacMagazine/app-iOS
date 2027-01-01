import Foundation
import MacMagazineLibrary
import SwiftData
import WidgetKit

@Model
public final class FeedDB {
    public var postId: String = ""
    public var title: String = ""
    public var subtitle: String = ""
    public var pubDate: Date = Date()
    public var author: String?
    public var artworkURL: String = ""
    public var link: String = ""
    public var categories: [String] = []
    public var excerpt: String = ""
    public var fullContent: String = ""
    public var favorite: Bool = false
    public var favoriteModifiedAt: Date = Date.distantPast
    public var read: Bool = false
    public var readModifiedAt: Date = Date.distantPast
    public var modifiedAt: Date = Date()

    public init(
        postId: String = "",
        title: String = "",
        subtitle: String = "",
        pubDate: Date = Date(),
        author: String? = nil,
        artworkURL: String = "",
        link: String = "",
        categories: [String] = [],
        excerpt: String = "",
        fullContent: String = "",
        favorite: Bool = false,
        favoriteModifiedAt: Date = Date.distantPast,
        read: Bool = false,
        readModifiedAt: Date = Date.distantPast,
        modifiedAt: Date = Date()
    ) {
        self.postId = postId
        self.title = title
        self.subtitle = subtitle
        self.pubDate = pubDate
        self.author = author
        self.artworkURL = artworkURL
        self.link = link
        self.categories = categories
        self.excerpt = excerpt
        self.fullContent = fullContent
        self.favorite = favorite
        self.favoriteModifiedAt = favoriteModifiedAt
        self.read = read
        self.readModifiedAt = readModifiedAt
        self.modifiedAt = modifiedAt
    }
}

extension FeedDB {
    public static func lastSeen(using context: ModelContext?) -> FeedDB? {
        let descriptor = FetchDescriptor<FeedDB>(predicate: #Predicate<FeedDB> { $0.read },
                                                 sortBy: [SortDescriptor(\FeedDB.modifiedAt, order: .reverse)])
        guard let context,
              let data = try? context.fetch(descriptor) else { return nil }
        return data.first
    }

    public static func mostRecent(using context: ModelContext?) -> FeedDB? {
        let descriptor = FetchDescriptor<FeedDB>(sortBy: [SortDescriptor(\FeedDB.pubDate, order: .reverse)])
        guard let context,
              let data = try? context.fetch(descriptor) else { return nil }
        return data.first
    }

    public static func post(at permalink: PostPermalink, using context: ModelContext?) -> FeedDB? {
        let path = permalink.path
        let descriptor = FetchDescriptor<FeedDB>(predicate: #Predicate<FeedDB> { $0.link.contains(path) })
        guard let context,
              let data = try? context.fetch(descriptor) else { return nil }
        return data.first
    }

    /// Returns the stored post with the same `postId`, inserting this one when there is none, so
    /// favorite and read marks always have a row to live in.
    public func stored(in context: ModelContext) -> FeedDB {
        let postId = postId
        let descriptor = FetchDescriptor<FeedDB>(predicate: #Predicate<FeedDB> { $0.postId == postId })
        if let existing = (try? context.fetch(descriptor))?.first {
            return existing
        }
        context.insert(self)
        try? context.save()
        return self
    }
}

// MARK: - Offers

extension FeedDB {
    /// Name of the site's `mm-ofertas` tag as it comes in every feed item.
    static let offersTag = "MM Ofertas"

    public var isOffer: Bool {
        Self.isOffer(categories)
    }

    /// SwiftData decodes `categories` on every read, so lists read it once per post and pass it on.
    fileprivate static func isOffer(_ categories: [String]) -> Bool {
        categories.contains { $0 == NewsCategory.offers.filterKey || $0 == offersTag }
    }

    fileprivate func isListed(under key: String) -> Bool {
        let categories = categories
        return categories.contains(key) && !Self.isOffer(categories)
    }
}

extension Array where Element == FeedDB {
    /// Posts shown for a category. Offers have their own tab, so no other list includes them.
    public func listed(in category: NewsCategory) -> [FeedDB] {
        switch category {
        case .offers: filter(\.isOffer)
        case .all: filter { !$0.isOffer }
        default: filter { $0.isListed(under: category.filterKey) }
        }
    }

    /// The first highlights of the list, without reading the posts after the last one.
    public func highlights(limit: Int) -> [FeedDB] {
        let key = NewsCategory.highlights.filterKey
        return Array(lazy.filter { $0.isListed(under: key) }.prefix(limit))
    }
}

extension FeedDB: ModelFavoritable {
    public static func deleteNonFavorites(using context: ModelContext?) {
        let descriptor = FetchDescriptor(predicate: #Predicate<FeedDB> { !$0.favorite })
        guard let context,
              let data = try? context.fetch(descriptor) else { return }
        data.forEach { context.delete($0) }
        try? context.save()
    }

    /// Flips `favorite` and stamps `favoriteModifiedAt`, so `deduplicate()` can tell this
    /// explicit action apart from a blank sync-created duplicate.
    public func toggleFavorite() {
        favorite.toggle()
        favoriteModifiedAt = Date()
        modifiedAt = Date()
    }
}

extension FeedDB: ModelReadable {
    public static func markAllAsRead(using context: ModelContext?) {
        let descriptor = FetchDescriptor<FeedDB>(predicate: #Predicate<FeedDB> { !$0.read })
        guard let context,
              let data = try? context.fetch(descriptor) else { return }
        for post in data {
            post.markAsRead()
        }
        try? context.save()
    }

    /// Flips `read` and stamps `readModifiedAt`, so `deduplicate()` can tell this explicit
    /// action apart from a blank sync-created duplicate.
    public func toggleRead() {
        read.toggle()
        readModifiedAt = Date()
        modifiedAt = Date()
    }

    /// Sets `read` to `true` and stamps `readModifiedAt`, so `deduplicate()` can tell this
    /// explicit action apart from a blank sync-created duplicate.
    public func markAsRead() {
        read = true
        readModifiedAt = Date()
        modifiedAt = Date()
    }
}

extension FeedDB: ModelPrioritizable {}

extension FeedDB: ModelDuplicable {
    public static func deduplicate(using context: ModelContext?) {
        deduplicate(matching: nil, using: context)
    }

    /// Checks only the given posts, for when a page arrives: reading every stored post takes long enough to be felt.
    static func deduplicate(postIds: [String], using context: ModelContext?) {
        deduplicate(matching: #Predicate { postIds.contains($0.postId) }, using: context)
    }

    private static func deduplicate(matching predicate: Predicate<FeedDB>?, using context: ModelContext?) {
        let descriptor = FetchDescriptor(
            predicate: predicate,
            sortBy: [SortDescriptor(\FeedDB.pubDate, order: .reverse)]
        )
        guard let context,
              let data = try? context.fetch(descriptor) else { return }

        FeedDB.resolveDuplicates(in: data, postId: \.postId, modifiedAt: \.modifiedAt) { survivor, group in
            if let latestFavorite = FeedDB.latest(
                in: group, value: { $0.favorite }, modifiedAt: { $0.favoriteModifiedAt },
                preferOnTie: { candidate, _ in candidate }
            ) {
                survivor.favorite = latestFavorite.value
                survivor.favoriteModifiedAt = latestFavorite.modifiedAt
            }
            if let latestRead = FeedDB.latest(
                in: group, value: { $0.read }, modifiedAt: { $0.readModifiedAt },
                preferOnTie: { candidate, _ in candidate }
            ) {
                survivor.read = latestRead.value
                survivor.readModifiedAt = latestRead.modifiedAt
            }
        } delete: { context.delete($0) }

        try? context.save()
    }
}
