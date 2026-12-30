import AnalyticsLibrary
import FeedLibrary
import MacMagazineLibrary
import SwiftUI
import UIComponentsLibrary

public extension View {
    func podcastMiniPlayer() -> some View {
        self.modifier(PodcastMiniPlayerModifier())
    }
}

private struct PodcastMiniPlayerModifier: ViewModifier {
    @Environment(PodcastPlayerManager.self) private var manager
    @Environment(\.shouldUseSidebar) private var shouldUseSidebar
    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject private var analytics: AnalyticsManager
    @Namespace private var animation

    @State private var bottomSafeArea: CGFloat = 0

    public init() {}

    public func body(content: Content) -> some View {
        if shouldUseSidebar {
            sidebarContent(content)
                .fullPlayerSheet(manager: manager, analytics: analytics)
        } else {
            tabBarContent(content)
                .fullPlayerSheet(manager: manager, analytics: analytics)
        }
    }

    @ViewBuilder
    private func sidebarContent(_ content: Content) -> some View {
        if let current = manager.currentPodcast {
            content
                .safeAreaInset(edge: .bottom, spacing: 16) {
                    miniPlayer(for: current)
                        .frame(maxWidth: 480, alignment: .center)
                        .frame(height: 60)
                        .padding(.horizontal, 20)
                        .glassEffect(.regular)
                        .expandingPlayerSource(isExpanded: manager.isFullscreen)
                        .padding(.horizontal, 16)
                        .padding(.bottom, MiniPlayerLayout.bottomPadding(forSafeArea: bottomSafeArea))
                }
                .onGeometryChange(for: CGFloat.self, of: \.safeAreaInsets.bottom) { bottomSafeArea = $0 }
        } else {
            content
        }
    }

    /// Keeps the same `TabView` when the mini player comes and goes. Wrapping it in an `if` rebuilds
    /// every tab, and UIKit crashes when that happens while the search field is active.
    @ViewBuilder
    private func tabBarContent(_ content: Content) -> some View {
        if #available(iOS 26.1, *) {
            content
                .tabBarMinimizeBehavior(manager.currentPodcast == nil ? .automatic : .onScrollDown)
                .tabViewBottomAccessory(isEnabled: manager.currentPodcast != nil) {
                    tabBarMiniPlayer
                }
        } else if manager.currentPodcast != nil {
            content
                .tabBarMinimizeBehavior(.onScrollDown)
                .tabViewBottomAccessory {
                    tabBarMiniPlayer
                }
        } else {
            content
        }
    }

    @ViewBuilder
    private var tabBarMiniPlayer: some View {
        if let current = manager.currentPodcast {
            miniPlayer(for: current)
                .matchedTransitionSource(id: "MINIPLAYER", in: animation)
                .padding(.horizontal, 8)
        }
    }

    private func miniPlayer(for podcast: PodcastDB) -> some View {
        MiniPlayerView(
            playerManager: manager,
            currentPodcast: podcast,
            colorScheme: colorScheme
        )
    }
}

private extension View {
    @ViewBuilder
    func fullPlayerSheet(manager: PodcastPlayerManager, analytics: AnalyticsManager) -> some View {
        if ProcessInfo.processInfo.isiOSAppOnMac {
            modifier(ExpandingPlayerModifier(manager: manager, analytics: analytics))
        } else {
            sheet(
                isPresented: Binding(
                    get: { manager.isFullscreen },
                    set: { manager.isFullscreen = $0 }
                )
            ) {
                FullPlayerView(
                    playerManager: manager,
                    backgroundGradientStyle: .fourTone
                )
                .environmentObject(analytics)
            }
        }
    }
}
