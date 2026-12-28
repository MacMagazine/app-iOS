import SwiftUI

/// Playback controls for the menu bar of the Mac and the iPad.
public struct PodcastMenuButtons: View {
    private static let skipInterval: Double = 15
    private static let rates: [Float] = [0.5, 0.75, 1, 1.25, 1.5, 1.75, 2]

    private let player: PodcastPlayerManager?

    private var isUnavailable: Bool { player?.currentPodcast == nil }

    public init(player: PodcastPlayerManager?) {
        self.player = player
    }

    public var body: some View {
        Button(player?.isPlaying == true ? "Pausar" : "Reproduzir") { player?.togglePlayPause() }
            .keyboardShortcut("p", modifiers: [.command, .option])
            .disabled(isUnavailable)

        Divider()

        Button("Avançar 15 segundos") { player?.skip(by: Self.skipInterval) }
            .keyboardShortcut(.rightArrow, modifiers: [.command, .option])
            .disabled(isUnavailable)
        Button("Retroceder 15 segundos") { player?.skip(by: -Self.skipInterval) }
            .keyboardShortcut(.leftArrow, modifiers: [.command, .option])
            .disabled(isUnavailable)
        Button("Próximo capítulo") { player?.toNextChapter() }
            .disabled(isUnavailable || player?.chapters.isEmpty == true)
        Button("Capítulo anterior") { player?.toPreviousChapter() }
            .disabled(isUnavailable || player?.chapters.isEmpty == true)

        Divider()

        Picker("Velocidade", selection: Binding(
            get: { player?.playbackRate ?? 1 },
            set: { player?.setPlaybackRate($0) }
        )) {
            ForEach(Self.rates, id: \.self) { rate in
                Text("\(rate.formatted())×").tag(rate)
            }
        }
        .pickerStyle(.menu)
        .disabled(isUnavailable)
    }
}
