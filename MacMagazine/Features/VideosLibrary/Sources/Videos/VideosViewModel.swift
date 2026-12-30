import Foundation
import NetworkLibrary
import StorageLibrary
import SwiftData
import UIComponentsLibrary
import UtilityLibrary
import YouTubeLibrary

@Observable
public class VideosViewModel {
    var options: Options = .home
    var status: APIStatus = .loading

    enum Options: Equatable {
        case home
        case search(text: String)
    }

    private let storage: Database
    private let mock: [NetworkMockData]?
    private var hasRemovedUnavailableVideos = false

    public let youtube: YouTubeAPI
    /// Search has its own player. Sharing the selection would open each video in both players at once.
    public let searchYouTube: YouTubeAPI

    static let language = "pt-BR"

    private static let salt = "AppDelegateNSObject"
    private static let apiKey: [UInt8] = [
        0, 57, 10, 37, 54, 21, 39, 23, 83, 36, 14, 127, 11, 12, 32, 88, 43, 20, 37, 57, 40, 59, 49, 9, 1, 86, 49, 34, 68, 92, 44, 50, 37, 58, 3, 47, 8, 38, 8
    ]

    let credentials = YouTubeCredentials(salt: salt,
                                         keys: [apiKey],
                                         playlistId: [20, 37, 70, 30, 44, 1, 41, 16, 8, 61, 4, 24, 1, 22, 43, 45, 28, 0, 5, 41, 69, 25, 8, 36],
                                         channelId: [20, 51, 70, 30, 44, 1, 41, 16, 8, 61, 4, 24, 1, 22, 43, 45, 28, 0, 5, 41, 69, 25, 8, 36])

    @MainActor
    var context: ModelContext { youtube.context }

    @MainActor
    func makeFresh() -> VideosViewModel {
        VideosViewModel(storage: storage, mock: mock)
    }

    @MainActor
    public init(storage: Database,
                mock: [NetworkMockData]? = nil) {
        self.storage = storage
        self.mock = mock

        self.youtube = YouTubeAPI(credentials: credentials,
                                  mock: mock,
                                  storage: storage,
                                  language: Self.language,
                                  filter: Filter(
                                    title: ["corte", "macmagazine", "no ar"],
                                    duration: "03:00"
                                  ))
        self.searchYouTube = YouTubeAPI(storage: storage, language: Self.language)
    }
}

// MARK: - Unavailable Videos -

extension VideosViewModel {
    /// Runs until it succeeds once per app launch. A failure leaves the saved videos as they are.
    @MainActor
    func removeUnavailableVideos() async {
        guard !hasRemovedUnavailableVideos, mock == nil else { return }
        let remover = UnavailableVideosRemover(apiKey: Obfuscator(with: Self.salt).reveal(key: Self.apiKey))
        do {
            try await remover.remove(from: context, keeping: youtube.selectedVideo?.videoId)
            hasRemovedUnavailableVideos = true
        } catch {
            return
        }
    }
}

// MARK: - Loading -

extension VideosViewModel {
    /// The package only fetches by itself while idle. Clearing the cache with this tab hidden starts a
    /// fetch that the system cancels right away, and the error would stay until the user tried again.
    static func needsFreshStart(status: APIStatus, hasFetched: Bool) -> Bool {
        guard !hasFetched else { return false }
        switch status {
        case .idle, .loading: return false
        case .done, .error: return true
        }
    }

    static func isAwaitingVideos(status: APIStatus,
                                 hasFetched: Bool,
                                 visibleCount: Int,
                                 storedCount: Int) -> Bool {
        guard visibleCount == 0 else { return false }
        switch status {
        case .idle: return !hasFetched || storedCount > 0
        case .loading: return true
        case .done: return storedCount > 0
        case .error: return storedCount > 0
        }
    }
}
