import Combine
import MacMagazineLibrary
import SwiftUI
@preconcurrency import WebKit

/// Style configuration for `ManagedWebView`.
public struct ManagedWebViewStyle {
    public var ignoredSafeAreaEdges: Edge.Set = []
    public var backForwardGesturesDisabled: Bool = false

    public init(
        ignoredSafeAreaEdges: Edge.Set = [],
        backForwardGesturesDisabled: Bool = false
    ) {
        self.ignoredSafeAreaEdges = ignoredSafeAreaEdges
        self.backForwardGesturesDisabled = backForwardGesturesDisabled
    }
}

/// A reusable view that manages the WebPage lifecycle, scenePhase crash
/// prevention, status overlay, and error handling.
///
/// Callers provide:
/// - A `pageProvider` closure that creates/returns the WebPage.
/// - A `loadAction` closure that iterates `page.load(...)` and returns on `.finished`.
/// - An optional `postLoadAction` for work after `.done` (e.g., navigation observation).
/// - An optional `onColorSchemeChange` callback for cookie updates on theme change.
/// - A `style` controlling visual presentation.
public struct ManagedWebView: View {
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.colorScheme) private var colorScheme

    @State private var viewStatus = WebViewStatus.idle
    @State private var isActive = true
    @State private var webViewReadyToRender = !ProcessInfo.processInfo.isiOSAppOnMac
    @State private var completedLoadTrigger: UUID?
    @State private var appliedColorScheme: ColorScheme?
    @State private var autoRetryAttempt = 0
    @State private var isRefreshing = false
    @State private var pullProgress: CGFloat = 0
    @State private var isAppActive = UIApplication.shared.applicationState == .active

    private static let refreshTimeoutSeconds = 20

    let style: ManagedWebViewStyle
    let pageProvider: @MainActor () async -> WebPage?
    var loadAction: (@MainActor (WebPage) async throws -> Void)?
    var postLoadAction: (@MainActor (WebPage) async -> Void)?
    var onColorSchemeChange: (@MainActor (WebPage, ColorScheme) async -> Void)?
    var retryAction: (@MainActor () -> Void)?
    var refreshAction: (@MainActor (WebPage) async -> Void)?
    var heldTapAction: (@MainActor (WebPage, CGRect) -> Void)?
    @Binding var page: WebPage?
    var reloadTrigger: UUID

    /// `retryAction` replaces the default retry (reloading the current page in place);
    /// use it when a retry needs a fresh page.
    /// `heldTapAction` receives the taps iOS kept from the page because it was still moving; see `WebViewHeldTap`.
    public init(
        style: ManagedWebViewStyle = .init(),
        pageProvider: @escaping @MainActor () async -> WebPage?,
        loadAction: (@MainActor (WebPage) async throws -> Void)? = nil,
        postLoadAction: (@MainActor (WebPage) async -> Void)? = nil,
        onColorSchemeChange: (@MainActor (WebPage, ColorScheme) async -> Void)? = nil,
        retryAction: (@MainActor () -> Void)? = nil,
        refreshAction: (@MainActor (WebPage) async -> Void)? = nil,
        heldTapAction: (@MainActor (WebPage, CGRect) -> Void)? = nil,
        page: Binding<WebPage?>,
        reloadTrigger: UUID = UUID()
    ) {
        self.style = style
        self.pageProvider = pageProvider
        self.loadAction = loadAction
        self.postLoadAction = postLoadAction
        self.onColorSchemeChange = onColorSchemeChange
        self.retryAction = retryAction
        self.refreshAction = refreshAction
        self.heldTapAction = heldTapAction
        self._page = page
        self.reloadTrigger = reloadTrigger
    }

    public var body: some View {
        ZStack {
            webview
            WebViewStatusOverlay(status: viewStatus, retryAction: retryRequestedByUser)
            if isRefreshing || pullProgress > 0 {
                RefreshIndicator(progress: pullProgress, isRefreshing: isRefreshing)
                    .frame(maxHeight: .infinity, alignment: .top)
                    .padding(.top, 12)
            }
        }
        .task(id: AutoRetryTrigger(status: viewStatus, isAppActive: isAppActive, attempt: autoRetryAttempt)) {
            await retryAutomaticallyIfNeeded()
        }
        .task(id: reloadTrigger) {
            let activePage: WebPage?
            if let existing = page {
                activePage = existing
            } else {
                activePage = await pageProvider()
                self.page = activePage
            }
            guard let activePage else { return }

            if !webViewReadyToRender {
                // On Mac, delay WebView insertion to escape the animation context
                // that NavigationSplitView applies during detail content transitions.
                try? await Task.sleep(for: .milliseconds(100))
                webViewReadyToRender = true
                // Yield to allow SwiftUI to render the WebView before loading content.
                try? await Task.sleep(for: .milliseconds(50))
            }

            guard WebViewLoadPolicy.shouldLoad(trigger: reloadTrigger,
                                               completedTrigger: completedLoadTrigger) else {
                viewStatus = .done
                return
            }

            await performLoad(on: activePage)
        }
        .onChange(of: scenePhase) { _, newPhase in
            isActive = newPhase == .active
            if newPhase == .active,
               WebViewLoadPolicy.needsColorSchemeReconciliation(current: colorScheme,
                                                                applied: appliedColorScheme) {
                handleColorSchemeChange(colorScheme)
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)) { _ in
            isAppActive = true
            autoRetryAttempt = 0
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.willResignActiveNotification)) { _ in
            isAppActive = false
        }
        .onChange(of: colorScheme) { _, newScheme in
            guard WebViewLoadPolicy.shouldHandleColorSchemeChange(scenePhase: scenePhase) else { return }
            handleColorSchemeChange(newScheme)
        }
    }
}

// MARK: - Private

private extension ManagedWebView {
    @ViewBuilder
    var webview: some View {
        if let page, isActive, webViewReadyToRender {
            content(for: page)
                .safeAreaInset()
                .macSoftTopEdge()
        }
    }

    func content(for page: WebPage) -> some View {
        WebView(page)
            .webViewBackForwardNavigationGestures(
                style.backForwardGesturesDisabled ? .disabled : .enabled
            )
            .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
            .webViewSoftTopEdgeEffect()
            .ignoresSafeArea(.container, edges: style.ignoredSafeAreaEdges)
            .opacity(viewStatus == .done ? 1 : 0)
            .background {
                if let refreshAction {
                    WebViewPullToRefresh(
                        onProgress: { pullProgress = $0 },
                        action: { await refresh(page, using: refreshAction) }
                    )
                }
            }
            .background {
                if let heldTapAction {
                    WebViewHeldTap { heldTapAction(page, $0) }
                }
            }
    }

    func refresh(_ page: WebPage, using action: @escaping @MainActor (WebPage) async -> Void) async {
        isRefreshing = true
        defer { isRefreshing = false }
        let reload = Task { @MainActor in await action(page) }
        let watchdog = Task { @MainActor in
            try? await Task.sleep(for: .seconds(Self.refreshTimeoutSeconds))
            reload.cancel()
        }
        await reload.value
        watchdog.cancel()
    }

    func handleColorSchemeChange(_ scheme: ColorScheme) {
        guard let onColorSchemeChange, let page else { return }
        appliedColorScheme = scheme
        Task {
            viewStatus = .loading
            await onColorSchemeChange(page, scheme)
            await performLoad(on: page)
        }
    }

    func retryRequestedByUser() {
        autoRetryAttempt = 0
        retry()
    }

    func retryAutomaticallyIfNeeded() async {
        guard let delay = WebViewLoadPolicy.autoRetryDelay(status: viewStatus,
                                                           isAppActive: isAppActive,
                                                           attempt: autoRetryAttempt) else { return }
        try? await Task.sleep(for: delay)
        guard !Task.isCancelled else { return }
        autoRetryAttempt += 1
        retry()
    }

    func retry() {
        if let retryAction {
            retryAction()
            return
        }
        guard let page else { return }
        Task { await performLoad(on: page) }
    }

    func performLoad(on page: WebPage) async {
        guard let loadAction else {
            viewStatus = .done
            completedLoadTrigger = reloadTrigger
            appliedColorScheme = colorScheme
            return
        }

        viewStatus = .loading
        do {
            try await loadAction(page)
            viewStatus = .done
            autoRetryAttempt = 0
            completedLoadTrigger = reloadTrigger
            appliedColorScheme = colorScheme
            if let postLoadAction {
                await postLoadAction(page)
            }
        } catch is CancellationError {
            // Task cancelled (view disappeared) — not an error
        } catch let error as WebPage.NavigationError {
            switch error {
            case .webContentProcessTerminated:
                completedLoadTrigger = nil
            default:
                if !Task.isCancelled {
                    viewStatus = .error(WebViewFailure(error))
                }
            }
        } catch {
            if !Task.isCancelled {
                viewStatus = .error(WebViewFailure(error))
            }
        }
    }
}

private struct AutoRetryTrigger: Equatable {
    let status: WebViewStatus
    let isAppActive: Bool
    let attempt: Int
}

// MARK: - SafeInset -

extension View {
    func safeAreaInset() -> some View {
        modifier(SafeAreaInsetModifier())
    }
}

private struct SafeAreaInsetModifier: ViewModifier {
    @Environment(\.theme) private var theme: ThemeColor
    @Environment(\.iPad) private var iPad

    @State private var orientation = UIDevice.current.orientation
    @State private var hasSideSafeArea = false

    private let orientationChangedNotification = NotificationCenter.default
        .publisher(for: UIDevice.orientationDidChangeNotification)
        .makeConnectable()
        .autoconnect()

    func body(content: Content) -> some View {
        page(content)
            .onGeometryChange(for: Bool.self) { proxy in
                max(proxy.safeAreaInsets.leading, proxy.safeAreaInsets.trailing) > 0
            } action: { hasSideSafeArea = $0 }
    }
}

private extension SafeAreaInsetModifier {
    @ViewBuilder
    func page(_ content: Content) -> some View {
        if iPad {
            background
                .safeAreaInset(edge: .trailing, spacing: sideSpacing) {
                    content
                }
        } else {
            background
                .safeAreaInset(edge: edge, spacing: sideSpacing) {
                    content
                }
                .onReceive(orientationChangedNotification) { _ in
                    orientation = UIDevice.current.orientation
                }
        }
    }

    var background: some View {
        (theme.web.background.color ?? Color.secondary)
            .ignoresSafeArea()
            .allowsHitTesting(false)
    }

    /// Without any space the page extends under the side safe area: the camera on iPhone, the sidebar on iPad.
    /// Where there is no side safe area, or next to the sidebar, the default space shows as an empty strip.
    var sideSpacing: CGFloat? {
        guard hasSideSafeArea else { return 0 }
        return iPad ? 1 : nil
    }

    var edge: HorizontalEdge {
        switch orientation {
        case .landscapeLeft: .trailing
        default: .leading
        }
    }
}

// MARK: - Refresh indicator

private struct RefreshIndicator: View {
    let progress: CGFloat
    let isRefreshing: Bool

    var body: some View {
        Group {
            if isRefreshing {
                ProgressView()
            } else {
                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(.secondary, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .frame(width: 20, height: 20)
                    .padding(2)
            }
        }
        .padding(12)
        .background(.regularMaterial, in: Circle())
        .opacity(isRefreshing ? 1 : min(1, progress * 2))
        .accessibilityLabel("Atualizando conteúdo")
    }
}
