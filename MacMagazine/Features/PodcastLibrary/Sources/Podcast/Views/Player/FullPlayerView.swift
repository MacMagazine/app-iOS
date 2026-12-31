import AnalyticsLibrary
import FeedLibrary
import MacMagazineLibrary
import MacMagazineUILibrary
import SwiftData
import SwiftUI
import UIComponentsLibrary

// MARK: - Gradient background styles -

enum Constants {
    static let coverURL = "https://macmagazine.com.br/wp-content/uploads/powerpress/capa.png"
    static let podcastName = "MacMagazine no Ar"
}

// MARK: - Gradient background styles -

enum PodcastBackgroundGradientStyle {
    case twoTone
    case threeTone
    case fourTone
}

// MARK: - Accessibility Sort Priority -

enum PlayerAccessibilityPriority {
    static let closeButton: Double = 13
    static let favoriteButton: Double = 12
    static let shareButton: Double = 11
    static let podcastTitle: Double = 10
    static let previousChapter: Double = 9
    static let progressSlider: Double = 8
    static let nextChapter: Double = 7
    static let speedButton: Double = 6
    static let skipBackwardButton: Double = 5
    static let playPauseButton: Double = 4
    static let skipForwardButton: Double = 3
    static let chaptersButton: Double = 2
    static let volumeSlider: Double = 1
}

// MARK: - PodcastPlayerView -

struct FullPlayerView: View {
    @EnvironmentObject private var analytics: AnalyticsManager
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.iPad) private var iPad
    @Environment(\.modelContext) private var modelContext
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @Bindable private var playerManager: PodcastPlayerManager

    private let backgroundGradientStyle: PodcastBackgroundGradientStyle

    @State private var isShowingSpeedDialog = false
    @State private var isShowingChapterDialog = false
    @State private var isUsingAdvancedSpeedControl = false
    @State private var backgroundGradientColors: [Color] = [.black, .black]
    @State private var isDarkBackground = false
    @State private var hasAppeared = false
    @State private var scrubbingTime: TimeInterval = 0
    @State private var portraitHeight: CGFloat = 0

    /// The controls share one row, which has no room for the largest sizes.
    private let controlSizes = DynamicTypeSize.large ... .accessibility2

    private var speedOptions: [Double] {
        [0.75, 1.0, 1.25, 1.5, 2.0]
    }

    init(
        playerManager: PodcastPlayerManager,
        backgroundGradientStyle: PodcastBackgroundGradientStyle
    ) {
        self.playerManager = playerManager
        self.backgroundGradientStyle = backgroundGradientStyle
    }

    // MARK: - Body

    var body: some View {
        playerWithChapters
            .trackScreen(AnalyticsConstants.Screen.podcastFullPlayer.name, analytics: analytics)
            .presentationDragIndicator(iPad ? .hidden : .visible)
    }

    /// A Mac only fades the sheets of iPad apps in and out, so there the chapters slide over the player themselves.
    @ViewBuilder
    private var playerWithChapters: some View {
        if ProcessInfo.processInfo.isiOSAppOnMac {
            player
                .accessibilityHidden(isShowingChapterDialog)
                .overlay {
                    ZStack {
                        if isShowingChapterDialog {
                            chapters
                                .background(.background)
                                .accessibilityElement(children: .contain)
                                .accessibilityAction(.escape) { isShowingChapterDialog = false }
                                .transition(reduceMotion ? .opacity : .move(edge: .bottom))
                        }
                    }
                    .animation(.smooth(duration: 0.4), value: isShowingChapterDialog)
                }
                .preferredColorScheme(isDarkBackground ? .dark : .light)
        } else {
            player
                .sheet(isPresented: $isShowingChapterDialog) {
                    chapters
                        .presentationDragIndicator(iPad ? .hidden : .visible)
                        .environmentObject(analytics)
                }
        }
    }

    private var chapters: some View {
        ChaptersView(
            playerManager: playerManager,
            backgroundGradientStyle: backgroundGradientStyle,
            isShowingChapterDialog: $isShowingChapterDialog
        )
    }

    var player: some View {
        ZStack {
            BackgroundView(
                chapter: playerManager.currentChapter,
                backgroundGradientColors: backgroundGradientColors,
                usesGradient: false
            )
            fullPlayerContent(podcast: playerManager.currentPodcast)
        }
        .preferredColorScheme(isDarkBackground ? .dark : .light)
        .onAppear {
            updateBackgroundGradient()
            hasAppeared = true
        }
        .onDisappear {
            playerManager.saveProgress()
            analytics.track(.buttonTap(
                buttonId: AnalyticsConstants.ButtonID.podcastCloseFullPlayer.id,
                screen: AnalyticsConstants.Screen.podcastFullPlayer.name
            ))
        }
        .onChange(of: playerManager.currentPodcast?.artworkURL) { _, value in
            updateBackgroundGradient(url: value)
        }
        .onChange(of: playerManager.currentChapter?.artworkData) { _, value in
            updateBackgroundGradient(data: value)
        }
    }

    // MARK: - Layout principal

    @ViewBuilder
    private func fullPlayerContent(podcast: PodcastDB?) -> some View {
        if let podcast {
            if verticalSizeClass == .compact {
                // Layout B - Horizontal (iPhone landscape fullscreen)
                HStack(spacing: 40) {
                    artworkView

                    VStack(spacing: typeSize > .large ? 8 : 20) {
                        HStack(spacing: 0) {
                            closeButton
                            Spacer()
                            actions
                        }

                        Spacer()

                        episodeHeader(podcast)

                        Spacer()

                        progressSlider
                        playbackControls
                        volumeSlider
                    }
                    .padding(.vertical, typeSize > .large ? 16 : 40)
                }
                .padding(.horizontal)
                // Turned sideways, the iPhone is too short for larger letters.
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)

            } else {
                // Layout A - Vertical (iPhone portrait medium + iPad centered)
                VStack(spacing: 16) {
                    HStack(spacing: 0) {
                        closeButton
                        Spacer()
                        actions
                    }
                    .padding(.top, 5)

                    artworkView
                        .layoutPriority(-1)

                    Spacer(minLength: 8)

                    episodeHeader(podcast)
                    progressSlider
                        .padding(.bottom, 16)
                    playbackControls
                        .padding(.bottom, 16)
                    volumeSlider
                        .padding(.bottom, PlayerLayout.bottomSpacing(forHeight: portraitHeight))
                }
                .padding(.horizontal)
                .frame(maxHeight: .infinity)
                .onGeometryChange(for: CGFloat.self, of: \.size.height) { portraitHeight = $0 }
            }
        }
    }
}

private extension FullPlayerView {
    var closeButton: some View {
        PlayerCloseButton(respondsToEscape: !isShowingChapterDialog) {
            playerManager.isFullscreen = false
        }
            .accessibilitySortPriority(PlayerAccessibilityPriority.closeButton)
    }

    @ViewBuilder
    var actions: some View {
        if let podcast = playerManager.currentPodcast?.toCardContent(
            using: modelContext,
            analytics: analytics,
            screen: "Podcast Full-player"
        ) {
            let favoriteButton = FavoriteButton(
                favorite: podcast.favorite,
                action: podcast.favoriteAction
            )
            .labelStyle(.iconOnly)
            .accessibilitySortPriority(PlayerAccessibilityPriority.favoriteButton)

            let shareButton = ShareButton(
                title: podcast.title,
                url: podcast.urlToShare
            )?
            .opticallyCentered()
            .accessibilitySortPriority(PlayerAccessibilityPriority.shareButton)

            FavoriteShareGlassContainer(
                favoriteView: favoriteButton,
                shareView: shareButton
            )
        }
    }
}

// MARK: - Controles de volume / AirPlay -

private extension FullPlayerView {
    @ViewBuilder
    var artworkView: some View {
        PodcastImageView(
            artworkData: playerManager.currentChapter?.artworkData,
            location: .player,
            fallback: { EmptyView() })
        .cornerRadius(24)
        .aspectRatio(1, contentMode: .fit)
        .frame(maxWidth: 540, maxHeight: 540)
        .scaleEffect(playerManager.isPlaying ? 0.95 : 0.85)
        .shadow(
            color: Color.black.opacity(0.3),
            radius: 28,
            x: 0,
            y: 16
        )
        .padding(.horizontal)
        .accessibilityHidden(true)
        .id(playerManager.currentChapter?.id ?? UUID())
        .transition(.opacity)
        .animation(
            .easeInOut(duration: 0.35),
            value: playerManager.isPlaying
        )
    }

    @ViewBuilder
    func episodeHeader(_ podcast: PodcastDB) -> some View {
        let date = PlayerFormatting.episodeDate(podcast.pubDate)
        let fade: CGFloat = 8

        VStack(alignment: .leading, spacing: 2) {
            Text(date)
                .font(.footnote)
                .shrinksToFitWidth()
                .foregroundStyle(.primary.opacity(0.6))

            Ticker(text: podcast.title, speed: 30, fadeWidth: fade, startPause: 2)
                .bold()
                .frame(minHeight: 28)
                .padding(.horizontal, -fade)

            Text(Constants.podcastName)
                .foregroundStyle(.primary.opacity(0.6))
                .shrinksToFitWidth()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityHidden(true)
        // VoiceOver never reads the continuously animating ticker, so a still layer speaks for it.
        .overlay {
            Color.clear
                .accessibilityElement()
                .accessibilityLabel("\(podcast.title), \(Constants.podcastName), \(date)")
                .accessibilityAddTraits(.isHeader)
                .accessibilitySortPriority(PlayerAccessibilityPriority.podcastTitle)
        }
    }

    @ViewBuilder
    var playbackControls: some View {
        ZStack {
            HStack {
                speedButton
                    .accessibilitySortPriority(PlayerAccessibilityPriority.speedButton)
                Spacer()
                chaptersButton
                    .accessibilitySortPriority(PlayerAccessibilityPriority.chaptersButton)
            }

            HStack(spacing: typeSize.isAccessibilitySize ? 24 : 40) {
                skipButton(
                    systemName: "gobackward.15",
                    label: "Voltar 15 segundos",
                    action: {
                        playerManager.skip(by: -15)
                        analytics.track(.buttonTap(
                            buttonId: AnalyticsConstants.ButtonID.podcastSkipMinus15.id,
                            screen: AnalyticsConstants.Screen.podcastFullPlayer.name
                        ))
                    }
                )
                .accessibilitySortPriority(PlayerAccessibilityPriority.skipBackwardButton)

                playPauseButton
                    .accessibilitySortPriority(PlayerAccessibilityPriority.playPauseButton)

                skipButton(
                    systemName: "goforward.15",
                    label: "Avançar 15 segundos",
                    action: {
                        playerManager.skip(by: 15)
                        analytics.track(.buttonTap(
                            buttonId: AnalyticsConstants.ButtonID.podcastSkipPlus15.id,
                            screen: AnalyticsConstants.Screen.podcastFullPlayer.name
                        ))
                    }
                )
                .accessibilitySortPriority(PlayerAccessibilityPriority.skipForwardButton)
            }
        }
        .tint(.primary)
        .dynamicTypeSize(controlSizes)
    }

    // MARK: - Progress slider (com tempo restante correto)

    @ViewBuilder
    var progressSlider: some View {
        let rawDuration = playerManager.duration
        let safeDuration = PlayerFormatting.safeDuration(rawDuration)
        let displayTime = PlayerFormatting.displayTime(
            playerManager.isScrubbing ? scrubbingTime : playerManager.currentTime,
            safeDuration: safeDuration
        )

        let remainingTime: TimeInterval = max(0, safeDuration - displayTime)

        VStack(spacing: 0) {
            HStack(spacing: 4) {
                Button(action: {
                    playerManager.toPreviousChapter()
                    analytics.track(.buttonTap(
                        buttonId: AnalyticsConstants.ButtonID.podcastPreviousChapter.id,
                        screen: AnalyticsConstants.Screen.podcastFullPlayer.name
                    ))
                },
                       label: {
                    Image(systemName: "backward.end")
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                })
                .font(.title3)
                .accessibilityLabel("Capítulo anterior")
                .tooltip("Capítulo anterior")
                .accessibilitySortPriority(PlayerAccessibilityPriority.previousChapter)

                Slider(
                    value: Binding(
                        get: { displayTime },
                        set: { newValue in
                            scrubbingTime = newValue
                            if !playerManager.isScrubbing {
                                playerManager.isScrubbing = true
                            }
                        }
                    ),
                    in: 0...safeDuration,
                    onEditingChanged: { editing in
                        if !editing {
                            playerManager.seek(to: scrubbingTime)
                            playerManager.isScrubbing = false
                        }
                    }
                )
                .sliderThumbVisibility(.hidden)
                .tint(.primary)
                .accessibilityLabel("Posição da reprodução")
                .accessibilityValue("\(PlayerFormatting.formatTime(displayTime)) de \(PlayerFormatting.formatTime(safeDuration))")
                .accessibilitySortPriority(PlayerAccessibilityPriority.progressSlider)

                Button(action: {
                    playerManager.toNextChapter()
                    analytics.track(.buttonTap(
                        buttonId: AnalyticsConstants.ButtonID.podcastNextChapter.id,
                        screen: AnalyticsConstants.Screen.podcastFullPlayer.name
                    ))
                },
                       label: {
                    Image(systemName: "forward.end")
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                })
                .font(.title3)
                .accessibilityLabel("Próximo capítulo")
                .tooltip("Próximo capítulo")
                .accessibilitySortPriority(PlayerAccessibilityPriority.nextChapter)
            }
            .dynamicTypeSize(controlSizes)

            HStack {
                Text(PlayerFormatting.formatTime(displayTime))
                Spacer()
                Text("-" + PlayerFormatting.formatTime(remainingTime))
            }
            .font(.caption)
            .shrinksToFitWidth()
            .foregroundColor(.primary.opacity(0.6))
            .padding(.horizontal, 48)
            .accessibilityHidden(true)
        }
    }

    // MARK: - Volume slider

    var volumeSlider: some View {
        HStack(spacing: 20) {
            Image(systemName: "speaker.wave.1")
                .foregroundColor(.secondary)
                .font(.title3)
                .accessibilityHidden(true)

            SystemVolumeView()
                .tint(.primary)
                .frame(height: 18)
                .accessibilityLabel("Volume")
                .accessibilitySortPriority(PlayerAccessibilityPriority.volumeSlider)

            Image(systemName: "speaker.wave.3")
                .foregroundColor(.secondary)
                .font(.title3)
                .accessibilityHidden(true)
        }
        .dynamicTypeSize(controlSizes)
    }

    @ViewBuilder
    var playPauseButton: some View {
        Button {
            playerManager.togglePlayPause()
            analytics.track(.buttonTap(
                buttonId: AnalyticsConstants.ButtonID.podcastTogglePlayPause.id,
                screen: AnalyticsConstants.Screen.podcastFullPlayer.name
            ))
        } label: {
            Image(systemName: playerManager.isPlaying ? "pause.fill" : "play.fill")
        }
        .scaledIconFont(size: 52, relativeTo: .largeTitle)
        .accessibilityLabel(playerManager.isPlaying ? "Pausar" : "Reproduzir")
        .tooltip(playerManager.isPlaying ? "Pausar" : "Reproduzir")
    }

    @ViewBuilder
    func skipButton(systemName: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
        }
        .font(.title)
        .accessibilityLabel(label)
        .tooltip(label)
    }
}

// MARK: - Chapter button -

private extension FullPlayerView {
    @ViewBuilder
    var chaptersButton: some View {
        if playerManager.chapters.isEmpty {
            EmptyView()
        } else {
            Button(action: {
                isShowingChapterDialog.toggle()
                analytics.track(.buttonTap(
                    buttonId: AnalyticsConstants.ButtonID.podcastShowChapters.id,
                    screen: AnalyticsConstants.Screen.podcastFullPlayer.name
                ))
            }, label: {
                Image(systemName: "music.note.list")
                    .opacity(0.6)
                    .font(.subheadline)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            })
            .accessibilityLabel("Lista de capítulos")
            .tooltip("Lista de capítulos")
        }
    }
}

// MARK: - Speed button + popup -

private extension FullPlayerView {
    @ViewBuilder
    var speedButton: some View {
        let currentSpeed = Double(playerManager.playbackRate)
        let isBoosted = abs(currentSpeed - 1.0) > 0.001

        let currentLabel = PlayerFormatting.formattedSpeedForButton(currentSpeed, isSelected: true)

        Button {
            isUsingAdvancedSpeedControl = false
            isShowingSpeedDialog = true
            analytics.track(.buttonTap(
                buttonId: AnalyticsConstants.ButtonID.podcastSpeedButton.id,
                screen: AnalyticsConstants.Screen.podcastFullPlayer.name
            ))
        } label: {
            Text(currentLabel)
                .opacity(0.6)
                .font(.subheadline)
                .padding(.horizontal, 4)
                .shadow(
                    color: isBoosted ? Color.primary.opacity(0.6) : .clear,
                    radius: isBoosted ? 2 : 0,
                    x: 0,
                    y: 0
                )
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
        }
        .accessibilityLabel("Velocidade de reprodução")
        .accessibilityValue(PlayerFormatting.accessibleSpeedValue(currentSpeed))
        .accessibilityAdjustableAction { direction in
            let currentSpeed = Double(playerManager.playbackRate)
            switch direction {
            case .increment:
                playerManager.setPlaybackRate(Float(min(currentSpeed + 0.25, 3.0)))
            case .decrement:
                playerManager.setPlaybackRate(Float(max(currentSpeed - 0.25, 0.5)))
            @unknown default:
                break
            }
        }
        .popover(
            isPresented: $isShowingSpeedDialog,
            attachmentAnchor: .rect(.bounds)
        ) {
            VStack(alignment: .leading, spacing: 12) {
                Text("Velocidade de reprodução")
                    .font(.headline)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top)
                    .padding(.bottom, 8)

                speedPopoverContent
                    .frame(maxWidth: .infinity, alignment: .center)
                    .presentationCompactAdaptation(.popover)

                Text(
                    isUsingAdvancedSpeedControl
                    ? "Ajuste a velocidade de reprodução"
                    : "Deslize para mais velocidades"
                )
                .font(.caption2)
                .foregroundColor(.secondary)
                .frame(maxWidth: .infinity, alignment: .center)
                .padding(.top, 4)
                .padding(.bottom)
                .accessibilityHidden(true)
            }
            .padding(.horizontal, 20)
            // Five speeds side by side have no room for larger letters.
            .dynamicTypeSize(.large ... .xxxLarge)
        }
    }

    @ViewBuilder
    var speedPopoverContent: some View {
        if isUsingAdvancedSpeedControl {
            advancedSpeedControl
        } else {
            simpleSpeedChips
                .highPriorityGesture(
                    DragGesture(minimumDistance: 8)
                        .onChanged { _ in
                            isUsingAdvancedSpeedControl = true
                        }
                )
        }
    }

    @ViewBuilder
    var simpleSpeedChips: some View {
        HStack(spacing: 10) {
            ForEach(speedOptions, id: \.self) { speed in
                Button {
                    playerManager.setPlaybackRate(Float(speed))
                    hapticTick()
                    isShowingSpeedDialog.toggle()
                    analytics.track(.buttonTap(
                        buttonId: AnalyticsConstants.ButtonID.podcastSpeed(speed).id,
                        screen: AnalyticsConstants.Screen.podcastFullPlayer.name
                    ))

                } label: {
                    let isSelected = abs(speed - Double(playerManager.playbackRate)) < 0.001

                    SpeedChip(
                        label: PlayerFormatting.formattedSpeedForButton(speed, isSelected: isSelected),
                        isSelected: isSelected
                    )
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(abs(speed - Double(playerManager.playbackRate)) < 0.001 ? .isSelected : [])
            }
        }
        .frame(minWidth: 200)
    }

    @ViewBuilder
    var advancedSpeedControl: some View {
        SpeedWheelPicker(
            value: Binding(
                get: { Double(playerManager.playbackRate) },
                set: { newValue in
                    playerManager.setPlaybackRate(Float(newValue))
                    hapticTick()
                    analytics.track(.buttonTap(
                        buttonId: AnalyticsConstants.ButtonID.podcastSpeedAdvanced(newValue).id,
                        screen: AnalyticsConstants.Screen.podcastFullPlayer.name
                    ))
                }
            ),
            minValue: 0.5,
            maxValue: 3.0,
            step: 0.1,
            width: 220,
            leftIcon: {
                Image(systemName: "tortoise.fill")
                    .scaledIconFont(size: 14, relativeTo: .footnote)
                    .foregroundStyle(.secondary)
            },
            rightIcon: {
                Image(systemName: "hare.fill")
                    .scaledIconFont(size: 14, relativeTo: .footnote)
                    .foregroundStyle(.secondary)
            }
        )
        .padding(.vertical, 4)
    }
}

private extension View {
    /// One line that shrinks when it is too wide, but never because the screen is short.
    func shrinksToFitWidth() -> some View {
        lineLimit(1)
            .minimumScaleFactor(0.5)
            .fixedSize(horizontal: false, vertical: true)
    }
}

// MARK: - Helpers (tempo, velocidade, haptic, degradê) -

private extension FullPlayerView {
    func hapticTick() {
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.impactOccurred()
    }

    func updateBackgroundGradient(
        url: String? = nil,
        data: Data? = nil
    ) {
        BackgroundViewModel.backgroundGradient(
            data: data,
            artworkURL: url ?? playerManager.currentPodcast?.artworkURL,
            backgroundGradientStyle: backgroundGradientStyle,
            backgroundGradientColors: $backgroundGradientColors,
            isDarkBackground: $isDarkBackground
        )
    }
}

// MARK: - Preview -

#Preview {
    @Previewable @State var playerManager = PodcastPlayerManager()

    let analytics = AnalyticsManager()

    let mockPodcast = PodcastDB(
        postId: "1",
        title: "MacMagazine no Ar #123: Especial WWDC 2024",
        subtitle: "Neste episódio especial, discutimos todas as novidades anunciadas na WWDC 2024",
        pubDate: Date(),
        artworkURL: "https://macmagazine.com.br/wp-content/uploads/2025/11/28-podcast-1260x709.jpg",
        podcastURL: "https://traffic.libsyn.com/secure/macmagazine/MacMagazine_no_Ar_001.mp3",
        podcastSize: 50_000_000,
        duration: "45:30",
        podcastFrame: "",
        favorite: false,
        playable: true
    )

    FullPlayerView(
        playerManager: playerManager,
        backgroundGradientStyle: .fourTone
    )
    .onAppear {
        playerManager.currentPodcast = mockPodcast
        playerManager.duration = 2_730
        playerManager.currentTime = 450
    }
    .environmentObject(analytics)

}
