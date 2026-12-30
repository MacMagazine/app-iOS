import Network
import WebKit

/// Tells `MMWebViewUserScripts.youTubeResolution` the resolution that suits the current connection.
@MainActor
public final class VideoResolutionMessageHandler: NSObject, WKScriptMessageHandlerWithReply {
    static let handlerName = "mmVideoResolution"

    public static let shared: VideoResolutionMessageHandler = {
        let handler = VideoResolutionMessageHandler()
        handler.followConnection()
        return handler
    }()

    var resolution = VideoResolution.fullHD

    /// Only affects pages loaded after this call, which can be made only once for each controller.
    public func install(on controller: WKUserContentController) {
        controller.addScriptMessageHandler(self, contentWorld: .page, name: Self.handlerName)
        controller.addUserScript(MMWebViewUserScripts.youTubeResolution)
    }

    public func userContentController(
        _ userContentController: WKUserContentController,
        didReceive message: WKScriptMessage
    ) async -> (Any?, String?) {
        (resolution.rawValue, nil)
    }
}

private extension VideoResolutionMessageHandler {
    func followConnection() {
        Task { [weak self] in
            for await path in NWPathMonitor() {
                self?.resolution = VideoResolution(
                    isExpensive: path.isExpensive,
                    isConstrained: path.isConstrained
                )
            }
        }
    }
}
