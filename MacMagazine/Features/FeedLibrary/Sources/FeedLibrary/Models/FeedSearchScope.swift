import MacMagazineLibrary

/// Part of the website covered by a search.
public enum FeedSearchScope: Sendable {
    case everything
    case posts
    case podcasts

    var query: (String, String)? {
        guard let (name, podcast) = NewsCategory.podcast.query else { return nil }
        return switch self {
        case .everything: nil
        case .posts: (name, "-\(podcast)")
        case .podcasts: (name, podcast)
        }
    }
}
