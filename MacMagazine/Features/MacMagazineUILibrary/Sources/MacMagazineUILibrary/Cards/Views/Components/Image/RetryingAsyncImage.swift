import Kingfisher
import MacMagazineLibrary
import SwiftUI

/// Remote thumbnail with the same Kingfisher pipeline as `CachedAsyncImage`, plus recovery from failed downloads.
public struct RetryingAsyncImage: View {
    private enum Retry {
        static let maxCount = 3
        static let interval: TimeInterval = 2
    }

    let url: URL
    let contentMode: SwiftUI.ContentMode
    let onLoad: ((UIImage) -> Void)?

    @State private var recovery = ImageLoadRecovery()

    public init(
        url: URL,
        contentMode: SwiftUI.ContentMode = .fit,
        onLoad: ((UIImage) -> Void)? = nil
    ) {
        self.url = url
        self.contentMode = contentMode
        self.onLoad = onLoad
    }

    public var body: some View {
        KFImage.url(url)
            .placeholder { ProgressView() }
            .cacheOriginalImage()
            .retry(maxCount: Retry.maxCount, interval: .seconds(Retry.interval))
            .onSuccess { result in
                recovery.recordSuccess()
                onLoad?(result.image)
            }
            .onFailure { _ in recovery.recordFailure() }
            .fade(duration: 0.25)
            .resizable()
            .aspectRatio(contentMode: contentMode)
            .id(recovery.reloadToken)
            .onReceive(NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)) { _ in
                recovery.appDidBecomeActive()
            }
    }
}
