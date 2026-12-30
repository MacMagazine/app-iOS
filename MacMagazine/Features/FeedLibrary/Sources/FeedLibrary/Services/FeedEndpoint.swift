import Foundation
import NetworkLibrary

enum APIDefinitions {
    static let mainDomain = "macmagazine.com.br"
    static let mainURL = "https://\(mainDomain)/"

    static let patraoLoginUrl = "\(mainURL)loginpatrao"
    static let patraoSuccessUrl = "\(mainURL)wp-admin/profile.php"

    static let privacyUrl = "\(mainURL)politica-privacidade/"
    static let termsUrl = "\(mainURL)termos-de-uso/"

    static let feed = "/feed/"
    static let year = "year"
    static let month = "monthnum"
    static let day = "day"
    static let paged = "paged"
    static let cat = "cat"
    static let tag = "tag"
    static let search = "s"
    static let orderBy = "orderby"
    static let order = "order"
}

extension Endpoint {
    /// Posts published on the same day as the given one.
    ///
    /// The empty search term is required: without it the site redirects date queries to the main
    /// feed, and queries by slug to an address that only browsers can open.
    static func posts(
        publishedWith permalink: PostPermalink,
        paged: Int
    ) -> Self {
        Endpoint(customHost: CustomHost(host: APIDefinitions.mainDomain),
                 api: APIDefinitions.feed,
                 queryItems: [
                    URLQueryItem(name: APIDefinitions.search, value: ""),
                    URLQueryItem(name: APIDefinitions.year, value: permalink.year),
                    URLQueryItem(name: APIDefinitions.month, value: permalink.month),
                    URLQueryItem(name: APIDefinitions.day, value: permalink.day),
                    URLQueryItem(name: APIDefinitions.paged, value: "\(paged)")
                 ])
    }

    static func posts(
        paged: Int = 0,
        query: (String, String)? = nil
    ) -> Self {
        var queryItems = [URLQueryItem(name: APIDefinitions.paged, value: "\(paged)")]
        if let (name, value) = query {
            queryItems.append(URLQueryItem(name: name, value: value))
        }
        return Endpoint(customHost: CustomHost(host: APIDefinitions.mainDomain),
                        api: APIDefinitions.feed,
                        queryItems: queryItems)
    }

    static func search(
        term: String,
        scope: FeedSearchScope,
        paged: Int = 0
    ) -> Self {
        var queryItems = [
            URLQueryItem(name: APIDefinitions.paged, value: "\(paged)"),
            URLQueryItem(name: APIDefinitions.search, value: term)
        ]
        if let (name, value) = scope.query {
            queryItems.append(URLQueryItem(name: name, value: value))
        }
        return Endpoint(customHost: CustomHost(host: APIDefinitions.mainDomain),
                        api: APIDefinitions.feed,
                        queryItems: queryItems)
    }

    /// Posts sorted by views, the same order as "Tendências da semana" on the website.
    /// `post_views` is provided by the site's MM Post Views plugin, and `paged` goes last
    /// because WordPress redirects any other order.
    static func mostViewed(paged: Int = 0) -> Self {
        Endpoint(customHost: CustomHost(host: APIDefinitions.mainDomain),
                 api: APIDefinitions.feed,
                 queryItems: [
                    URLQueryItem(name: APIDefinitions.orderBy, value: "post_views"),
                    URLQueryItem(name: APIDefinitions.order, value: "desc"),
                    URLQueryItem(name: APIDefinitions.paged, value: "\(paged)")
                 ])
    }
}
