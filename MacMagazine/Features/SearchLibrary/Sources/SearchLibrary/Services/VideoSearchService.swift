import Foundation
import VideosLibrary

@MainActor
protocol VideoSearchServiceProtocol {
    /// - Parameter limit: How many videos to return at most, starting from the newest.
    func search(intent: QueryIntent, limit: Int?) async -> [SearchResult]
}

struct VideoSearchService: VideoSearchServiceProtocol {
    let catalog: VideoCatalog

    func search(intent: QueryIntent, limit: Int?) async -> [SearchResult] {
        guard intent.contentTypes.isEmpty || intent.contentTypes.contains(.video) else { return [] }
        await catalog.prepare()
        let videos = catalog.videos(matching: intent.videoSearchText)
        return videos.prefix(limit ?? videos.count).map { $0.toSearchResult() }
    }
}

extension QueryIntent {
    /// The query without the words that describe what is being looked for, which titles don't have.
    var videoSearchText: String {
        let ignored = PortugueseLexicon.stopWords
            .union(PortugueseLexicon.videoKeywords)
            .union(PortugueseLexicon.recencyKeywords)
        let words = originalQuery.split(whereSeparator: \.isWhitespace).filter { word in
            !ignored.contains(word.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil))
        }
        return words.isEmpty ? originalQuery : words.joined(separator: " ")
    }
}
