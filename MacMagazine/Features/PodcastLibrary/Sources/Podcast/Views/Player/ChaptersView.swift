import AnalyticsLibrary
import MacMagazineLibrary
import SwiftUI
import UIComponentsLibrary

struct ChaptersView: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    @EnvironmentObject private var analytics: AnalyticsManager
    @Bindable private var playerManager: PodcastPlayerManager
    @Binding private var isShowingChapterDialog: Bool

    @State private var backgroundGradientColors: [Color] = [.black, .black]
    @State private var isDarkBackground = false

    private let backgroundGradientStyle: PodcastBackgroundGradientStyle

    init(
        playerManager: PodcastPlayerManager,
        backgroundGradientStyle: PodcastBackgroundGradientStyle,
        isShowingChapterDialog: Binding<Bool>
    ) {
        self.playerManager = playerManager
        self.backgroundGradientStyle = backgroundGradientStyle
        _isShowingChapterDialog = isShowingChapterDialog
    }

    var body: some View {
        ZStack {
            BackgroundView(
                chapter: playerManager.currentChapter,
                backgroundGradientColors: backgroundGradientColors,
                usesGradient: false
            )
            .ignoresSafeArea()

            // Sets the sheet apart from the full player, which shares the same artwork background.
            Color.black
                .opacity(isDarkBackground ? 0.4 : 0.2)
                .ignoresSafeArea()
                .accessibilityHidden(true)

            content
        }
        .trackScreen(
            AnalyticsConstants.Screen.podcastChapters.name,
            previous: nil,
            analytics: analytics
        )
        .preferredColorScheme(isDarkBackground ? .dark : .light)
        .onAppear {
            updateBackgroundGradient(data: playerManager.currentChapter?.artworkData)
        }
        .onChange(of: playerManager.currentChapter?.artworkData) { _, value in
            updateBackgroundGradient(data: value)
        }
    }
}

// MARK: - UI

private extension ChaptersView {
    var content: some View {
        ScrollView {
            LazyVStack(spacing: 10) {
                ForEach(playerManager.chapters, id: \.id) { chapter in
                    chapterRow(chapter)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 32)
            .padding(.bottom, 24)
        }
        .scrollIndicators(.hidden)
        .safeAreaInset(edge: .top, alignment: .leading, spacing: 0) {
            PlayerCloseButton { isShowingChapterDialog = false }
        }
    }

    var durationIcon: some View {
        Image(systemName: "microphone")
            .scaledIconFont(size: 14, relativeTo: .callout)
    }

    func chapterRow(_ chapter: PodcastChapter) -> some View {
        return Button {
            playerManager.seek(to: chapter.start.seconds)
            isShowingChapterDialog.toggle()
        } label: {
            HStack(spacing: 12) {
                PodcastImageView(
                    artworkData: chapter.artworkData,
                    location: .chapter,
                    fallback: { Rectangle().fill(.clear) }
                )
                .frame(width: 44, height: 44)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

                VStack(alignment: .leading, spacing: 8) {
                    Text(chapter.title)
                        .font(isActive(for: chapter) ? .body.weight(.bold) : .body.weight(.semibold))
                        .foregroundStyle(.primary)
                        .multilineTextAlignment(.leading)

                    let timesLayout = typeSize.isAccessibilitySize
                        ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6))
                        : AnyLayout(HStackLayout(spacing: 12))

                    timesLayout {
                        HStack(spacing: 6) {
                            Image(systemName: "clock")
                                .scaledIconFont(size: 14, relativeTo: .callout)
                            Text(chapter.startString)
                        }

                        if !typeSize.isAccessibilitySize {
                            Spacer()
                        }

                        HStack(spacing: 6) {
                            if typeSize.isAccessibilitySize {
                                durationIcon
                            }
                            Text(chapter.durationString)
                            if !typeSize.isAccessibilitySize {
                                durationIcon
                            }
                        }
                    }
                    .font(.callout)
                    .lineLimit(1)
                    .foregroundStyle(.primary.opacity(0.7))

                    if isActive(for: chapter) {
                        TimelineView(.animation) { _ in
                            progressBar(for: chapter)
                        }
                        .transition(.opacity)
                    }
                }

                Spacer(minLength: 0)
            }
            .padding(.vertical, 12)
            .padding(.horizontal, 12)
            .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(chapter.title), começando em \(chapter.startString) com duração de \(chapter.durationString).")
        .background {
            cardBackground(for: chapter)
        }
        .scaleEffect(isActive(for: chapter) ? 1.035 : 1.0)
        .animation(.spring(response: 0.35, dampingFraction: 0.85), value: isActive(for: chapter))
    }
}

// MARK: - Card background (glass + highlight + “band” que acompanha o tempo)

private extension ChaptersView {
    func cardBackground(for chapter: PodcastChapter) -> some View {
        return RoundedRectangle(cornerRadius: 16, style: .continuous)
            .fill(.ultraThinMaterial)
            .overlay {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(
                        .white.opacity(
                            isActive(for: chapter) ? 0.35 : (isDarkBackground ? 0.10 : 0.18)
                        ),
                        lineWidth: isActive(for: chapter) ? 1.2 : 0.5
                    )
            }
    }

    func chapterTintColor(for chapter: PodcastChapter) -> Color {
        chapter.backgroundColor(at: playerManager.currentTime, using: backgroundGradientColors)
    }
}

// MARK: - Progress bar

private extension ChaptersView {
    func progressBar(for chapter: PodcastChapter) -> some View {
        let progress = Double(progress(for: chapter))

        return Slider(
            value: .constant(progress),
            in: 0...1
        )
        .tint(.white.opacity(isDarkBackground ? 0.75 : 0.65))
        .sliderThumbVisibility(.hidden)
        .frame(height: 3)
        .padding(.top, 2)
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}

// MARK: - Active/progress helpers

private extension ChaptersView {
    @MainActor
    func isActive(for chapter: PodcastChapter) -> Bool {
        playerManager.currentChapter == chapter
    }

    func progress(for chapter: PodcastChapter) -> CGFloat {
        let time = playerManager.currentTime
        let start = chapter.start.seconds
        let end = chapter.end.seconds
        let denom = max(0.001, end - start)
        return CGFloat((time - start) / denom)
    }
}

// MARK: - Background

private extension ChaptersView {
    func updateBackgroundGradient(data: Data? = nil) {
        BackgroundViewModel.backgroundGradient(
            data: data,
            artworkURL: Constants.coverURL,
            backgroundGradientStyle: backgroundGradientStyle,
            backgroundGradientColors: $backgroundGradientColors,
            isDarkBackground: $isDarkBackground
        )
    }
}
