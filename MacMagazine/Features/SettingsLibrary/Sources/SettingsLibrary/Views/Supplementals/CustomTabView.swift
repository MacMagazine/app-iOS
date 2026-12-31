import MacMagazineAnalytics
import MacMagazineLibrary
import SwiftUI

struct CustomTabView: View {
    @EnvironmentObject private var analytics: AnalyticsManager
    @Environment(\.shouldUseSidebar) private var shouldUseSidebar
    @Environment(\.theme) private var theme: ThemeColor
    @Environment(SettingsViewModel.self) private var settingsViewModel
    @State private var viewModel = CustomizationViewModel()

    var body: some View {
        Section {
            optionsView
        } header: {
            headerView
        }

        .task {
            viewModel.storage = settingsViewModel.storage
            viewModel.get()
        }
    }
}

private extension CustomTabView {
    var headerView: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Abas")
                .font(.headline)
            Text("Defina a ordem das abas do aplicativo")
                .font(.caption)
        }
        .foregroundColor(theme.text.terciary.color)
        .accessibilityElement(children: .combine)
    }

    var optionsView: some View {
        ForEach($viewModel.tabs, id: \.self) { $tab in
            Label(tab.rawValue, systemImage: tab.icon)
                .moveDisabled(shouldDisableMove(tab))
        }
        .onMove(perform: moveItems)
    }
}

private extension CustomTabView {
    func moveItems(fromIndex: IndexSet, newIndex: Int) {
        viewModel.tabs.move(fromOffsets: fromIndex, toOffset: newIndex)
        Task {
            await viewModel.change(viewModel.tabs)
            analytics.track(.orderChanged(name: AnalyticsConstants.GenericEvent.tabOrder.name, items: viewModel.tabs.map(\.rawValue)))
        }
    }

    func shouldDisableMove(_ tab: AppTabs) -> Bool {
        switch tab {
        case .settings: shouldUseSidebar
        case .live, .search: true
        default: false
        }
    }
}
