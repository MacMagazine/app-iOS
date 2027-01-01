import MacMagazineAnalytics
import MacMagazineLibrary
import MacMagazineUILibrary
import SwiftUI
@preconcurrency import WebKit

public struct SettingsView: View {
    @EnvironmentObject private var analytics: AnalyticsManager
    @Environment(\.theme) var theme: ThemeColor
    @Environment(SessionState.self) private var sessionState
    @Environment(SettingsViewModel.self) private var settingsViewModel

    @State private var presentingContent = AboutViewModel.ButtonAction.none
    @State private var isPresentingLoginPatrao = false
    @State private var editMode = EditMode.active
    @State var isPatrao = false
    @State var urlToOpen: URL?

    public init() {}

    public var body: some View {
        settingsContent
            .windowSheet(isPresented: Binding(get: { presentingContent != .none },
                                              set: { _ in presentingContent = .none })) {
                ContentSheet(
                    url: presentingContent.url,
                    title: "",
                    onDismiss: { presentingContent = .none },
                    analytics: analytics
                )
            }

            .windowSheet(isPresented: $isPresentingLoginPatrao) {
                PatronLoginSheet(
                    onLoginSuccess: {
                        isPatrao = true
                        isPresentingLoginPatrao = false
                    },
                    onDismiss: { isPresentingLoginPatrao = false },
                    analytics: analytics
                )
            }
    }
}

private extension SettingsView {
    var settingsContent: some View {
        ZStack {
            (theme.main.background.color ?? Color.secondary).ignoresSafeArea()
            List {
                SubscriptionView(
                    isPatrao: $isPatrao,
                    isPresentingLoginPatrao: $isPresentingLoginPatrao,
                    urlToOpen: $urlToOpen
                )
                appearance
                posts
                AboutView(presentingContent: $presentingContent)
            }
            .scrollEdgeEffectStyle(.soft, for: .top)
            .defaultButtonAtEnd(
                opensWindow: true,
                isLoading: settingsViewModel.subscriptionViewModel.isLoadingProducts
            )
            .navigationTitle(AppTabs.settings.rawValue)
        }
        .contentMargins(.top, 20, for: .scrollContent)
        .trackScreen(
            "Ajustes",
            analytics: analytics
        )
    }

    var posts: some View {
        NavigationLink {
            List {
                PushOptionsView()
                    .id(sessionState.onboardingRestartToken)
                ReadingPreferencesView()
                    .id(sessionState.onboardingRestartToken)
                OffersPreferencesView()
                PostsVisibilityView()
            }
            .scrollEdgeEffectStyle(.soft, for: .top)
            .defaultButtonAtEnd()
            .navigationTitle("Posts")
            .navigationBarTitleDisplayMode(.inline)
            .environment(\.editMode, $editMode)
            .trackScreen(
                "Ajustes > Posts",
                analytics: analytics
            )

        } label: {
            Label("Posts", systemImage: "newspaper")
        }
    }

    var appearance: some View {
        NavigationLink {
            List {
                AppearanceView()
                TextSizeView()
                IconsView()
                CustomTabView()
                TabBarPreferencesView()
                CustomSocialView()
            }
            .scrollEdgeEffectStyle(.soft, for: .top)
            .defaultButtonAtEnd()
            .navigationTitle("Aparência")
            .navigationBarTitleDisplayMode(.inline)
            .environment(\.editMode, $editMode)
            .trackScreen(
                "Ajustes > Aparência",
                analytics: analytics
            )

        } label: {
            Label("Aparência", systemImage: "highlighter.badge.ellipsis")
        }
    }
}

// MARK: - Content Sheet (Terms / Privacy)

private struct ContentSheet: View {
    @Environment(\.colorScheme) private var colorScheme
    @State private var page: WebPage?

    let url: String
    let title: String
    let onDismiss: () -> Void
    let analytics: AnalyticsManager

    var body: some View {
        NavigationStack {
            ManagedWebView(
                style: .init(ignoredSafeAreaEdges: .bottom),
                pageProvider: {
                    let configuration = WebPage.Configuration()
                    configuration.userContentController.addUserScript(
                        MMWebViewUserScripts.hideSiteHeader
                    )
                    return WebPage(configuration: configuration)
                },
                loadAction: { page in
                    guard let requestURL = URL(string: url) else { return }
                    for try await event in page.load(URLRequest(url: requestURL)) {
                        if case .finished = event { return }
                    }
                },
                page: $page
            )
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .webPageToolbar()
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(action: onDismiss,
                           label: { Image(systemName: "xmark") })
                    .tint(.primary)
                    .keyboardShortcut(.cancelAction)
                    .accessibilityLabel("Fechar")
                }
            }
            .onChange(of: colorScheme) {
                page?.reload()
            }
        }
        .trackScreen(title, analytics: analytics)
    }
}

// MARK: - Patron Login Sheet

private struct PatronLoginSheet: View {
    @State private var page: WebPage?

    let onLoginSuccess: () -> Void
    let onDismiss: () -> Void
    let analytics: AnalyticsManager

    var body: some View {
        NavigationStack {
            ManagedWebView(
                style: .init(ignoredSafeAreaEdges: .bottom),
                pageProvider: { makeLoginPage() },
                loadAction: { page in
                    guard let requestURL = URL(string: URLs.login) else { return }
                    for try await event in page.load(URLRequest(url: requestURL)) {
                        if case .finished = event { return }
                    }
                },
                postLoadAction: { page in
                    do {
                        for try await event in page.navigations {
                            if case .committed = event, let url = page.url {
                                if url.absoluteString.hasPrefix(URLs.success) {
                                    onLoginSuccess()
                                }
                            }
                        }
                    } catch {
                    }
                },
                page: $page
            )
            .navigationTitle("Login para patrões")
            .navigationBarTitleDisplayMode(.inline)
            .webPageToolbar()
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(action: onDismiss,
                           label: { Image(systemName: "xmark") })
                    .tint(.primary)
                    .keyboardShortcut(.cancelAction)
                    .accessibilityLabel("Fechar")
                }
            }
        }
        .trackScreen("Login para patrões", analytics: analytics)
    }

    private func makeLoginPage() -> WebPage {
        let configuration = WebPage.Configuration()
        configuration.userContentController.addUserScript(
            MMWebViewUserScripts.removeBackToBlog
        )
        return WebPage(configuration: configuration)
    }
}

// MARK: - Web Page Toolbar

private extension View {
    func webPageToolbar() -> some View {
        modifier(WebPageToolbarModifier())
    }
}

/// The settings window of the Mac paints its bars like the lists, not like the pages of the site.
private struct WebPageToolbarModifier: ViewModifier {
    @Environment(\.theme) private var theme: ThemeColor

    func body(content: Content) -> some View {
        if ProcessInfo.processInfo.isiOSAppOnMac {
            content
                .toolbarBackground(theme.web.background.color ?? Color.secondary, for: .navigationBar)
                .toolbarBackgroundVisibility(.visible, for: .navigationBar)
        } else {
            content
        }
    }
}

#if DEBUG

#Preview {
    let storage = Database(models: [SettingsDB.self], inMemory: true)

    NavigationStack {
        SettingsView()
    }
        .environment(\.theme, ThemeColor())
        .environment(SettingsViewModel(storage: storage, models: []))
        .environment(SessionState())
        .environment(OffersBadge())
        .environment(TabBarPreferences())
}
#endif
