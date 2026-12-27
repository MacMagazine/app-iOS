import MacMagazineLibrary
import SwiftUI

public struct PlaybackProgressBar: View {
    @Environment(\.theme) private var theme: ThemeColor

    private let progress: PlaybackProgress
    private let height: CGFloat = 4
    // Enough to stay visible when the rounded corner of a card cuts the start of the bar.
    private let minimumWidth: CGFloat = 24

    public init(progress: PlaybackProgress) {
        self.progress = progress
    }

    public var body: some View {
        GeometryReader { geo in
            Rectangle()
                .fill(.white.opacity(0.4))
                .overlay(alignment: .leading) {
                    Rectangle()
                        .fill(theme.progress.background.color ?? .red)
                        .frame(width: max(minimumWidth, geo.size.width * progress.fraction))
                }
        }
        .frame(height: height)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

#if DEBUG
#Preview {
    VStack(spacing: 30) {
        ForEach([1.0, 30, 100], id: \.self) { current in
            if let progress = PlaybackProgress(current: current, duration: "01:40") {
                PlaybackProgressBar(progress: progress)
            }
        }
    }
    .padding()
    .background(.gray)
}
#endif
