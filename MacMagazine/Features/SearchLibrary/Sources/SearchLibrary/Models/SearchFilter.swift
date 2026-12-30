import FeedLibrary

enum SearchFilter: String, CaseIterable {
    case all = "Tudo"
    case posts = "Posts"
    case videos = "Vídeos"
    case podcast = "Podcasts"

    var resultType: SearchResultType? {
        switch self {
        case .all: nil
        case .posts: .news
        case .videos: .video
        case .podcast: .podcast
        }
    }

    /// What to ask the website for. It has no YouTube videos, which are only searched on the device.
    var remoteScope: FeedSearchScope? {
        switch self {
        case .all: .everything
        case .posts: .posts
        case .videos: nil
        case .podcast: .podcasts
        }
    }
}

extension [SearchResult] {
    func matching(_ filter: SearchFilter) -> [SearchResult] {
        guard let type = filter.resultType else { return self }
        return self.filter { $0.type == type }
    }
}
