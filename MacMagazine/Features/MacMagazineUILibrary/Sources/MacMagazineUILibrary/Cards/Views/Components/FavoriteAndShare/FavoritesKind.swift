public enum FavoritesKind: Sendable {
    case posts
    case categoryPosts
    case offers
    case podcasts
    case videos

    var emptyMessage: String {
        switch self {
        case .posts: "Nenhum post favoritado"
        case .categoryPosts: "Nenhum post favoritado nesta categoria"
        case .offers: "Nenhuma oferta favoritada"
        case .podcasts: "Nenhum podcast favoritado"
        case .videos: "Nenhum vídeo favoritado"
        }
    }

    func description(count: Int) -> String {
        switch self {
        case .posts, .categoryPosts: count == 1 ? "1 post" : "\(count) posts"
        case .offers: count == 1 ? "1 oferta" : "\(count) ofertas"
        case .podcasts: count == 1 ? "1 podcast" : "\(count) podcasts"
        case .videos: count == 1 ? "1 vídeo" : "\(count) vídeos"
        }
    }
}
