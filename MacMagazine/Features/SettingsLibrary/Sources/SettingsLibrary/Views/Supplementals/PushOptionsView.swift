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
            Text("Todos").tag(PushPreference.all)
                .accessibilityLabel(PushPreference.all.accessibilityText(selected: viewModel.type == PushPreference.all))

            Text("Destaques").tag(PushPreference.featured)
                .accessibilityLabel(PushPreference.featured.accessibilityText(selected: viewModel.type == PushPreference.featured))

            Text("Nenhum").tag(PushPreference.none)
                .accessibilityLabel(PushPreference.none.accessibilityText(selected: viewModel.type == PushPreference.none))
        }
        .pickerStyle(.segmented)
        .disabled(viewModel.isDenied)
        .onChange(of: viewModel.type) { _, value in
            guard !viewModel.isDenied else { return }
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
