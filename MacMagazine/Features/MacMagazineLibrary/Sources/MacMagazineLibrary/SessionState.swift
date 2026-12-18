import Foundation
import Observation

@MainActor
@Observable
public class SessionState {
    public var hasFetchedPodcasts = false
    public var hasFetchedVideos = false

    public var isPlayingPodcasts = false
    public var isPlayingVideos = false

    public var notPlaying: Bool { !isPlayingPodcasts && !isPlayingVideos }

    public var hasFetchedFeed = false

    /// Changes every time local content is wiped, so lists that are already on screen know to fetch again.
    public private(set) var contentResetToken = UUID()

    /// Changes when the onboarding must be shown again (e.g. after resetting the app).
    public private(set) var onboardingRestartToken = UUID()

    public init() {}

    public func requestOnboardingRestart() {
        onboardingRestartToken = UUID()
    }

    public func resetFetchedContent() {
        hasFetchedFeed = false
        hasFetchedVideos = false
        hasFetchedPodcasts = false
        contentResetToken = UUID()
    }
}
