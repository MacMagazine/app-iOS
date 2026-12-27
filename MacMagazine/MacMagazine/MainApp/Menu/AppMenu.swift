import MacMagazineUILibrary
import Observation
import PodcastLibrary
import SwiftUI

/// Points the menu bar, which is shared by all windows, to the main window in use.
@MainActor
@Observable
final class AppMenu {
    static let shared = AppMenu()

    var target: MenuTarget?
}

/// What the menu bar shows and does for one main window.
@MainActor
@Observable
final class MenuTarget {
    let viewModel: MainViewModel
    let content = ContentActions()

    var player: PodcastPlayerManager?
    var selectedSection: String?
    /// `nil` when the layout has no sidebar.
    var isSidebarVisible: Bool?

    @ObservationIgnored
    var navigate: ((any CaseIterable & Equatable) -> Void)?
    @ObservationIgnored
    var toggleSidebar: (() -> Void)?
    @ObservationIgnored
    var search: (() -> Void)?

    init(viewModel: MainViewModel) {
        self.viewModel = viewModel
    }
}

extension EnvironmentValues {
    @Entry var menuTarget: MenuTarget?
}
