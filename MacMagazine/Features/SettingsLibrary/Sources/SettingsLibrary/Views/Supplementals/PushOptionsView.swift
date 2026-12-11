import AnalyticsLibrary
import MacMagazineLibrary
import SwiftUI
import UIComponentsLibrary

struct PushOptionsView: View {
    @EnvironmentObject private var analytics: AnalyticsManager
    @Environment(\.theme) private var theme: ThemeColor
    @Environment(SettingsViewModel.self) private var settingsViewModel
    @State private var viewModel = PushOptionsViewModel()

    var body: some View {
        Section {
            optionsView
        } header: {
            headerView
        }
        .task {
            viewModel.storage = settingsViewModel.storage
            await viewModel.get()
        }
    }
}

private extension PushOptionsView {
    var headerView: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Notificações")
                .font(.headline)
            Text("Escolha de quais posts você deseja receber notificações")
                .font(.caption)
        }
        .foregroundColor(theme.text.terciary.color)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Escolha de quais posts você deseja receber notificações")
    }

    @ViewBuilder
    var optionsView: some View {
        Picker("", selection: $viewModel.type) {
            Text("Todos").tag(PushPreferences.all)
                .accessibilityLabel(PushPreferences.all.accessibilityText(selected: viewModel.type == PushPreferences.all))

            Text("Destaques").tag(PushPreferences.featured)
                .accessibilityLabel(PushPreferences.featured.accessibilityText(selected: viewModel.type == PushPreferences.featured))

            Text("Nenhum").tag(PushPreferences.none)
                .accessibilityLabel(PushPreferences.none.accessibilityText(selected: viewModel.type == PushPreferences.featured))
        }
        .pickerStyle(.segmented)
        .disabled(viewModel.isDenied)
        .onChange(of: viewModel.type) { _, value in
            analytics.track(.buttonTap(
                buttonId: AnalyticsConstants.ButtonID.pushNotifications("\(value)").id,
                screen: AnalyticsConstants.Screen.settingsPosts.name
            ))
            #if os(iOS)
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            #endif
            Task { await viewModel.change(value) }
        }
    }
}
