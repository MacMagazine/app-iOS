import Foundation
import MacMagazineUILibrary

/// Every video of the channel, kept in memory and shared by Mídias and Busca.
@MainActor
@Observable
public final class VideoCatalog {
    enum Status: Equatable {
        case idle
        case loading
        case done
        case failed
    }

    /// The videos to be listed, from the newest to the oldest.
    public private(set) var videos: [Video] = []
    private(set) var status: Status = .idle

    @ObservationIgnored private var videosByID: [String: Video] = [:]
    @ObservationIgnored private var updatedAt: Date?
    @ObservationIgnored private var task: Task<Void, Never>?
    @ObservationIgnored private let service: any VideoCatalogServiceProtocol
    @ObservationIgnored private let now: () -> Date

    /// How often the website looks for new videos.
    private static let lifetime: TimeInterval = 5 * 60

    public convenience init() {
        self.init(service: VideoCatalogService())
    }

    init(
        service: any VideoCatalogServiceProtocol,
        now: @escaping () -> Date = { Date() }
    ) {
        self.service = service
        self.now = now
    }
}

public extension VideoCatalog {
    /// Updates the list unless that was done a moment ago.
    func load() async {
        if let updatedAt, now().timeIntervalSince(updatedAt) < Self.lifetime { return }
        await refresh()
    }

    /// Makes sure there is something to search, waiting for the network only when nothing was saved yet.
    func prepare() async {
        await showSaved()
        if videos.isEmpty {
            await load()
        }
    }

    /// Updates the list, showing the saved one meanwhile. A failure keeps the videos already on screen.
    func refresh() async {
        if let task { return await task.value }

        // Not tied to the caller, so leaving the screen halfway doesn't throw the download away.
        let task = Task { await update() }
        self.task = task
        await task.value
        self.task = nil
    }

    /// Forgets the downloaded list and gets it again.
    func reset() async {
        await task?.value
        await service.clear()
        show([])
        updatedAt = nil
        await refresh()
    }

    /// Also finds the short clips, which are not listed but can be among the favorites.
    func video(withID id: String) -> Video? {
        _ = videos
        return videosByID[id]
    }

    /// The videos with every word of the text in the title, from the newest to the oldest.
    func videos(matching text: String) -> [Video] {
        let words = text.searchWords
        guard !words.isEmpty else { return [] }
        return videos.filter { video in
            let titleWords = video.title.searchWords
            return words.allSatisfy { word in titleWords.contains { $0.matches(word) } }
        }
    }
}

private extension VideoCatalog {
    func update() async {
        status = .loading
        await showSaved()
        do {
            if let latest = try await service.latest() {
                show(latest)
            }
            updatedAt = now()
            status = .done
        } catch {
            status = .failed
        }
    }

    func showSaved() async {
        guard videos.isEmpty else { return }
        let saved = await service.saved()
        // The download may have finished meanwhile.
        guard videos.isEmpty else { return }
        show(saved)
    }

    func show(_ all: [Video]) {
        videosByID = Dictionary(all.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        videos = all.filter { !$0.isPodcastClip }.sorted { $0.pubDate > $1.pubDate }
    }
}

extension Video {
    private static let clipWords = ["corte", "macmagazine", "no ar"]
    private static let clipLength = 180.0

    /// Short excerpts of the podcast, which would crowd out the other videos.
    var isPodcastClip: Bool {
        guard let length = PlaybackProgress.length(of: duration), length <= Self.clipLength else { return false }
        return Self.clipWords.allSatisfy { title.localizedCaseInsensitiveContains($0) }
    }
}

private extension String {
    var searchWords: [String] {
        folding(options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "pt_BR"))
            .split { !$0.isLetter && !$0.isNumber }
            .map(String.init)
    }

    /// Numbers only match whole ones, so that "17" finds "17e" but not "2017".
    func matches(_ word: String) -> Bool {
        guard word.allSatisfy(\.isNumber) else { return contains(word) }
        return hasPrefix(word) && dropFirst(word.count).first?.isNumber != true
    }
}
