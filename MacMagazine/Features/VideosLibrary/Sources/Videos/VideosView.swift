import AnalyticsLibrary
import MacMagazineLibrary
import StorageLibrary
import SwiftData
import SwiftUI
import UIComponentsLibrary
import YouTubeLibrary

public struct VideosView: View {
    @Environment(SessionState.self) private var sessionState
    @Environment(\.theme) private var theme: ThemeColor
    @EnvironmentObject private var analytics: AnalyticsManager
    @State var viewModel: VideosViewModel
    @State private var search: String = ""
    @Query private var storedVideos: [VideoDB]
    @Binding private var favorite: Bool
    @Binding var scrollPosition: ScrollPosition

    public init(
        storage: Database,
        favorite: Binding<Bool>,
        scrollPosition: Binding<ScrollPosition>
    ) {
        self.viewModel = VideosViewModel(storage: storage)
        _favorite = favorite
        _scrollPosition = scrollPosition
    }

    public init(
        viewModel: VideosViewModel,
        favorite: Binding<Bool>,
        scrollPosition: Binding<ScrollPosition>
    ) {
        self.viewModel = viewModel
        _favorite = favorite
        _scrollPosition = scrollPosition
    }

    public var body: some View {
        VideosList(
            card: AdaptiveVideoCard(
                context: viewModel.context,
                analytics: analytics
            ),
            api: viewModel.youtube,
            scrollPosition: $scrollPosition,
            favorite: favorite,
            search: search
        )
        .optionalCaptions()
        .reliableVideoOpening(api: viewModel.youtube)
        .id(ObjectIdentifier(viewModel))
        .overlay {
            if isAwaitingVideos {
                loadingCover
            }
        }
        .refreshCommand { try? await viewModel.youtube.getVideos() }
        .onAppear {
            startOverIfNeeded()
            bindFetchedState()

            if sessionState.isPlayingPodcasts {
                viewModel.youtube.selectedVideo = nil
                sessionState.isPlayingPodcasts = false
            }
        }
        .task {
            await viewModel.removeUnavailableVideos()
        }
        .onChange(of: sessionState.contentResetToken) {
            viewModel = viewModel.makeFresh()
            bindFetchedState()
        }
        .onChange(of: viewModel.youtube.selectedVideo) { _, value in
            sessionState.isPlayingVideos = (value != nil)
            if let value {
                analytics.track(.buttonTap(
                    buttonId: AnalyticsConstants.ButtonID.videoStarted(id: value.videoId).id,
                    screen: AnalyticsConstants.Screen.videos.name
                ))
            } else {
                analytics.track(.buttonTap(
                    buttonId: AnalyticsConstants.ButtonID.videoStopped.id,
                    screen: AnalyticsConstants.Screen.videos.name
                ))
            }
        }
        .onChange(of: sessionState.isPlayingPodcasts) { _, value in
            if value {
                viewModel.youtube.selectedVideo = nil
            }
        }
    }
}

private extension VideosView {
    func startOverIfNeeded() {
        guard viewModel.youtube.selectedVideo == nil,
              VideosViewModel.needsFreshStart(
                status: viewModel.youtube.status,
                hasFetched: sessionState.hasFetchedVideos
              ) else { return }
        viewModel = viewModel.makeFresh()
    }

    func bindFetchedState() {
        viewModel.youtube.update(hasFetchedVideos: Binding(
            get: { sessionState.hasFetchedVideos },
            set: { value in
                sessionState.hasFetchedVideos = value
                VideoThumbnailRefresher.shared.recheck()
            }
        ))
    }

    var isAwaitingVideos: Bool {
        !favorite && search.isEmpty && VideosViewModel.isAwaitingVideos(
            status: viewModel.youtube.status,
            hasFetched: sessionState.hasFetchedVideos,
            visibleCount: storedVideos.count,
            storedCount: viewModel.youtube.numberOfVideos()
        )
    }

    // The package's list shows its network error whenever it has no videos, including the moment
    // between the end of a fetch and the saved videos reaching the screen. The delayed removal
    // keeps that error hidden while it fades out.
    var loadingCover: some View {
        ProgressView()
            .padding(.vertical, 20)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .background(theme.main.background.color ?? Color.secondary)
            .transition(.asymmetric(insertion: .identity,
                                    removal: .opacity.animation(.easeOut(duration: 0.2).delay(0.4))))
    }
}

#Preview {
    let storage = Database(models: [VideoDB.self], inMemory: true)
    VideosView(
        storage: storage,
        favorite: .constant(false),
        scrollPosition: .constant(.init())
    )
    .environment(\.theme, ThemeColor())
}
