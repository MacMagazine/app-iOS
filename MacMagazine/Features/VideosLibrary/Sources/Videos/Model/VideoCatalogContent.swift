import Foundation

/// The file published by the "MM App Videos" plugin of the website.
struct VideoCatalogContent: Decodable {
    struct Entry: Decodable {
        let id: String
        let title: String
        let date: Date
        let duration: Int
        let views: Int
        let likes: Int
        let image: String
    }

    let videos: [Entry]

    static func videos(in data: Data) throws -> [Video] {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(Self.self, from: data).videos.map(Video.init)
    }
}

private extension Video {
    init(_ entry: VideoCatalogContent.Entry) {
        self.init(
            id: entry.id,
            title: entry.title,
            pubDate: entry.date,
            duration: Self.formatted(seconds: entry.duration),
            views: entry.views,
            likes: entry.likes,
            artworkURL: entry.image
        )
    }

    static func formatted(seconds: Int) -> String {
        let duration = Duration.seconds(seconds)
        return seconds < 3600
            ? duration.formatted(.time(pattern: .minuteSecond(padMinuteToLength: 2)))
            : duration.formatted(.time(pattern: .hourMinuteSecond(padHourToLength: 2)))
    }
}
