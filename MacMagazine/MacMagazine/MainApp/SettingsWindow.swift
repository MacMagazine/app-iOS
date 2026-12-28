import LoggerLibrary
import MacMagazineLibrary
import MacMagazineUILibrary
import SettingsLibrary
import StorageLibrary
import SwiftData
import SwiftUI
import UIComponentsLibrary
import UIKit

/// The separate settings window shown when the app runs on a Mac.
@MainActor
enum SettingsWindow {
    static let size = CGSize(width: 620, height: 850)

    private static let activityType = "com.brit.macmagazine.settings"
    private static let sessionKey = "isSettingsWindow"

    static func open() {
        let request = if let session = UIApplication.shared.openSessions.first(where: isSettings) {
            UISceneSessionActivationRequest(session: session)
        } else {
            UISceneSessionActivationRequest(
                role: .windowApplication,
                userActivity: NSUserActivity(activityType: activityType)
            )
        }

        UIApplication.shared.activateSceneSession(for: request) { error in
            Logger(category: "MacMagazineV5").error(error.localizedDescription)
        }
    }

    static func close() {
        guard let session = UIApplication.shared.openSessions.first(where: isSettings) else { return }
        UIApplication.shared.requestSceneSessionDestruction(session, options: nil) { error in
            Logger(category: "MacMagazineV5").error(error.localizedDescription)
        }
    }

    static func isRequested(by options: UIScene.ConnectionOptions, in session: UISceneSession) -> Bool {
        options.userActivities.contains { $0.activityType == activityType } || isSettings(session)
    }

    static func markAsSettings(_ session: UISceneSession) {
        session.userInfo = [sessionKey: true]
    }

    private static func isSettings(_ session: UISceneSession) -> Bool {
        session.userInfo?[sessionKey] as? Bool == true
    }
}

/// Paints the title bar like the lists below it, so that the whole window has a single color.
final class SettingsUIWindow: UIWindow {
    static let barColor = UIColor.systemGroupedBackground

    var onSheetChange: ((Bool) -> Void)?

    override init(windowScene: UIWindowScene) {
        super.init(windowScene: windowScene)

        let appearance = UINavigationBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = Self.barColor
        appearance.shadowColor = .clear
        let navigationBar = UINavigationBar.appearance(whenContainedInInstancesOf: [Self.self])
        navigationBar.standardAppearance = appearance
        navigationBar.scrollEdgeAppearance = appearance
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

    private var hasNativeButton: Bool { windowState?.hasNativeButton == true }

    var body: some View {
        VStack(spacing: 0) {
            NavigationStack {
                SettingsView()
                    .navigationBarTitleDisplayMode(.inline)
            }
            .scrollEdgeEffectHidden()
            footer
        }
        .background(Color(SettingsUIWindow.barColor), ignoresSafeAreaEdges: .all)
        .background { closeWithEscape }
        .tint(viewModel.theme.tertiary.background.color)
        .modelContainer(viewModel.storage.sharedModelContainer)
        .environment(viewModel.pushNotification)
        .environment(viewModel.settingsViewModel)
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
            .keyboardShortcut(hasNativeButton ? nil : .defaultAction)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
        .opacity(hasNativeButton ? 0 : 1)
        .allowsHitTesting(!hasNativeButton)
        .accessibilityHidden(hasNativeButton)
    }

    var closeWithEscape: some View {
        Button("Fechar", action: SettingsWindow.close)
            .keyboardShortcut(.cancelAction)
            .opacity(0)
            .accessibilityHidden(true)
    }
}
