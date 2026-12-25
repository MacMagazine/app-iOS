enum SocialNetwork: String, CaseIterable {
    case facebook
    case twitter
    case threads
    case bluesky
    case instagram
    case mastodon

    var title: String {
        switch self {
        case .facebook: "Facebook"
        case .twitter: "X"
        case .threads: "Threads"
        case .bluesky: "Bluesky"
        case .instagram: "Instagram"
        case .mastodon: "Mastodon"
        }
    }

    var url: String {
        switch self {
        case .facebook: "https://www.facebook.com/macmagazine"
        case .twitter: "https://x.com/macmagazine"
        case .threads: "https://www.threads.com/@macmagazine"
        case .bluesky: "https://bsky.app/profile/macmagazine.com.br"
        case .instagram: "https://www.instagram.com/macmagazine"
        case .mastodon: "https://mastodon.social/@macmagazine"
        }
    }
}
