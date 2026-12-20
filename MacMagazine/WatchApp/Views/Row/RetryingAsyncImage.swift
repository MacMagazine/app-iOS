import Kingfisher
import MacMagazineLibrary
import SwiftUI

/// Watch counterpart of `MacMagazineUILibrary.RetryingAsyncImage`, which is iOS only.
struct RetryingAsyncImage: View {
    private enum Retry {
        static let maxCount = 3
        static let interval: TimeInterval = 2
    }

    let url: URL
    let contentMode: SwiftUI.ContentMode

    @Environment(\.scenePhase) private var scenePhase
    @State private var recovery = ImageLoadRecovery()

    init(url: URL, contentMode: SwiftUI.ContentMode = .fit) {
        self.url = url
        self.contentMode = contentMode
    }

    var body: some View {
        KFImage.url(url)
            .placeholder { ProgressView() }
            .cacheOriginalImage()
            .retry(maxCount: Retry.maxCount, interval: .seconds(Retry.interval))
            .onSuccess { _ in recovery.recordSuccess() }
            .onFailure { _ in recovery.recordFailure() }
            .fade(duration: 0.25)
            .resizable()
            .aspectRatio(contentMode: contentMode)
            .id(recovery.reloadToken)
            .onChange(of: scenePhase) {
                guard scenePhase == .active else { return }
                recovery.appDidBecomeActive()
            }
    }
}
