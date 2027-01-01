import MacMagazineLibrary
import MacMagazineUILibrary
import SettingsLibrary
import SwiftData
import SwiftUI
import UIKit

/// The separate settings window shown when the app runs on a Mac.
@MainActor
enum SettingsWindow {
    private static let width: CGFloat = 620
    private static let initialHeight: CGFloat = 792
    /// macOS draws iPad apps at 77% and rounds the window down, which would leave the content a point to scroll.
    private static let macScale: CGFloat = 0.77
    private static let roundingMargin: CGFloat = 2
    private static let heightKey = "settingsWindowHeight"

    /// Opens with the height of the last time, so that the window does not change size in sight.
    static func open(_ windowScene: UIWindowScene) {
        let height = UserDefaults.standard.double(forKey: heightKey)
        resize(windowScene, to: height > 0 ? height : initialHeight)
    }

    /// Follows the height of each screen. Only the one of the first screen is kept for the next time.
    static func fit(_ window: UIWindow, to height: CGFloat, opensWindow: Bool, state: MacWindowState) {
        guard let windowScene = window.windowScene else { return }
        if opensWindow { UserDefaults.standard.set(Double(height), forKey: heightKey) }

        let size = size(fitting: height, in: windowScene)
        guard let restrictions = windowScene.sizeRestrictions, abs(restrictions.maximumSize.height - size.height) >= roundingMargin else {
            return
        }
        let currentHeight = window.bounds.height
        let isAnimated = state.animateHeight(to: size.height, in: window) {
            restrict(windowScene, to: size)
        }
        guard isAnimated else {
            restrict(windowScene, to: size)
            return
        }
        restrictions.minimumSize.height = min(currentHeight, size.height)
        restrictions.maximumSize.height = max(currentHeight, size.height)
    }

    private static func resize(_ windowScene: UIWindowScene, to height: CGFloat) {
        restrict(windowScene, to: size(fitting: height, in: windowScene))
    }

    /// The content scrolls when a small screen does not leave room for all of it.
    private static func size(fitting height: CGFloat, in windowScene: UIWindowScene) -> CGSize {
        let availableHeight = windowScene.screen.bounds.height * 0.85 / macScale
        return CGSize(width: width, height: min(height + roundingMargin, availableHeight))
    }

    private static func restrict(_ windowScene: UIWindowScene, to size: CGSize) {
        windowScene.sizeRestrictions?.minimumSize = size
        windowScene.sizeRestrictions?.maximumSize = size
    }

    private static let activityType = "com.brit.macmagazine.settings"
    private static let sessionKey = "isSettingsWindow"

    /// Settings change the main window, so without it that is the one that opens.
    static func open() {
        guard AppMenu.shared.target != nil else {
            openMainWindow()
            return
        }

        let request = if let session = UIApplication.shared.openSessions.first(where: isSettings) {
            UISceneSessionActivationRequest(session: session)
        } else {
            UISceneSessionActivationRequest(
                role: .windowApplication,
                userActivity: NSUserActivity(activityType: activityType)
            )
        }

        activate(request)
    }

    static func openMainWindow() {
        let request = if let session = UIApplication.shared.openSessions.first(where: { !isSettings($0) }) {
            UISceneSessionActivationRequest(session: session)
        } else {
            UISceneSessionActivationRequest(role: .windowApplication)
        }
        activate(request)
    }

    static func close() {
        guard let session = UIApplication.shared.openSessions.first(where: isSettings) else { return }
        UIApplication.shared.requestSceneSessionDestruction(session, options: nil) { error in
            AppLogger(category: "MacMagazineV5").error(error.localizedDescription)
        }
    }

    static func isRequested(by options: UIScene.ConnectionOptions, in session: UISceneSession) -> Bool {
        options.userActivities.contains { $0.activityType == activityType } || isSettings(session)
    }

    static func markAsSettings(_ session: UISceneSession) {
        session.userInfo = [sessionKey: true]
    }

    private static func activate(_ request: UISceneSessionActivationRequest) {
        UIApplication.shared.activateSceneSession(for: request) { error in
            AppLogger(category: "MacMagazineV5").error(error.localizedDescription)
        }
    }

    private static func isSettings(_ session: UISceneSession) -> Bool {
        session.userInfo?[sessionKey] as? Bool == true
    }
}

/// Paints the title bar like the lists below it, with a line in between only while they are scrolled.
final class SettingsUIWindow: UIWindow {
    static let barColor = UIColor.systemGroupedBackground
    /// The line is so thin on a Mac that the color of separators would hardly be seen.
    private static let lineColor = UIColor.secondaryLabel

    var onSheetChange: ((Bool) -> Void)?

    override init(windowScene: UIWindowScene) {
        super.init(windowScene: windowScene)

        let appearance = UINavigationBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = Self.barColor
        appearance.shadowColor = .clear
        let navigationBar = UINavigationBar.appearance(whenContainedInInstancesOf: [Self.self])
        navigationBar.scrollEdgeAppearance = appearance

        let scrolledAppearance = UINavigationBarAppearance(barAppearance: appearance)
        scrolledAppearance.shadowColor = Self.lineColor
        navigationBar.standardAppearance = scrolledAppearance
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { nil }

    override func didAddSubview(_ subview: UIView) {
        super.didAddSubview(subview)
        notifySheetChange()
    }

    override func willRemoveSubview(_ subview: UIView) {
        super.willRemoveSubview(subview)
        notifySheetChange()
    }

    private func notifySheetChange() {
        let sheet = rootViewController?.presentedViewController
        if let sheet { alignTop(of: sheet) }
        onSheetChange?(sheet.map { !$0.isBeingDismissed } ?? false)
    }

    /// The hidden title bar still counts as safe area, which only the root controller gives back.
    private func alignTop(of sheet: UIViewController) {
        guard [.fullScreen, .overFullScreen].contains(sheet.modalPresentationStyle),
              let rootViewController else { return }
        sheet.additionalSafeAreaInsets.top = rootViewController.additionalSafeAreaInsets.top
    }
}

struct SettingsWindowView: View {
    let viewModel: MainViewModel

    @Environment(\.macWindowState) private var windowState

    var body: some View {
        VStack(spacing: 0) {
            NavigationStack {
                SettingsView()
                    .navigationBarTitleDisplayMode(.inline)
            }
            .scrollEdgeEffectHidden()
            if windowState?.needsButton == true { footer }
        }
        .background(Color(SettingsUIWindow.barColor), ignoresSafeAreaEdges: .all)
        .background { closeWithEscape }
        .tint(viewModel.theme.tertiary.background.color)
        .modelContainer(viewModel.storage.sharedModelContainer)
        .environment(viewModel.pushNotification)
        .environment(viewModel.settingsViewModel)
        .environment(viewModel.offersBadge)
        .environment(viewModel.tabBarPreferences)
        .environment(viewModel.sessionState)
        .environment(\.theme, viewModel.theme)
        .environment(\.removeAds, viewModel.settingsViewModel.removeAds)
        .environment(\.horizontalSizeClass, .regular)
        .environmentObject(viewModel.analytics)
        .windowColorScheme(viewModel.settingsViewModel.colorSchema)
    }
}

private extension SettingsWindowView {
    var footer: some View {
        HStack {
            Spacer()
            Button(action: SettingsWindow.close) {
                Text("OK")
                    .frame(minWidth: 80)
            }
            .buttonStyle(.borderedProminent)
            .tint(viewModel.theme.button.primary.color)
            .keyboardShortcut(.defaultAction)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
    }

    var closeWithEscape: some View {
        Button("Fechar", action: SettingsWindow.close)
            .keyboardShortcut(.cancelAction)
            .opacity(0)
            .accessibilityHidden(true)
    }
}
