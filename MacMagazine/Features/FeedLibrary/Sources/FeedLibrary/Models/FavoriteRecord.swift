import Foundation

/// The favorite mark of a post, with what is needed to store the post where it doesn't exist yet.
struct FavoriteRecord: Codable, Equatable {
    let postId: String
    let title: String
    let subtitle: String
    let pubDate: Date
    let author: String?
    let artworkURL: String
    let link: String
    let categories: [String]
    let excerpt: String
    let favorite: Bool
    let favoriteModifiedAt: Date
}

extension FavoriteRecord {
    init(post: FeedDB) {
        self.init(
            postId: post.postId,
            title: post.title,
            subtitle: post.subtitle,
            pubDate: post.pubDate,
            author: post.author,
            artworkURL: post.artworkURL,
            link: post.link,
            categories: post.categories,
            excerpt: post.excerpt,
            favorite: post.favorite,
            favoriteModifiedAt: post.favoriteModifiedAt
        )
    }

    var newPost: FeedDB {
        FeedDB(
            postId: postId,
            title: title,
            subtitle: subtitle,
            pubDate: pubDate,
            author: author,
            artworkURL: artworkURL,
            link: link,
            categories: categories,
            excerpt: excerpt,
            favorite: favorite,
            favoriteModifiedAt: favoriteModifiedAt
        )
    }
}

extension [FavoriteRecord] {
    init(compressed data: Data) throws {
        let json = try (data as NSData).decompressed(using: .zlib) as Data
        self = try JSONDecoder().decode(Self.self, from: json)
    }

    func compressed() throws -> Data {
        try (JSONEncoder().encode(self) as NSData).compressed(using: .zlib) as Data
    }
}
