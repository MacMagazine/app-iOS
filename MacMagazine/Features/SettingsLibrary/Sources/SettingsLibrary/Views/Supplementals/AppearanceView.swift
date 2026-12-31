import MacMagazineAnalytics
import MacMagazineLibrary
import SwiftUI

struct AppearanceView: View {
    @EnvironmentObject private var analytics: AnalyticsManager
    @Environment(\.theme) private var theme: ThemeColor
    @Environment(SettingsViewModel.self) private var settingsViewModel
    @State private var viewModel = AppearanceViewModel()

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

        .onChange(of: viewModel.mode) { _, value in
            analytics.track(.buttonTap(
                buttonId: AnalyticsConstants.ButtonID.theme("\(value)").id,
                screen: AnalyticsConstants.Screen.settingsAppearance.name
            ))
            Task { await viewModel.change(value) }
        }
    }
}

private extension AppearanceView {
    var headerView: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Tema")
                .font(.headline)
            Text("Escolha o tema do aplicativo")
                .font(.caption)
        }
        .foregroundColor(theme.text.terciary.color)
        .accessibilityElement(children: .combine)
    }

    var optionsView: some View {
        Picker("", selection: $viewModel.mode) {
            Text("Clara").tag(ColorScheme.light)
                .accessibilityLabel(ColorScheme.light.accessibilityText)

            Text("Escura").tag(ColorScheme.dark)
                .accessibilityLabel(ColorScheme.dark.accessibilityText)

            Text("Sistema").tag(ColorScheme.system)
                .accessibilityLabel(ColorScheme.system.accessibilityText)
        }
        .pickerStyle(.segmented)
    }
}

#if DEBUG
import StorageLibrary

#Preview {
    let storage = Database(models: [SettingsDB.self], inMemory: true)

    List {
        AppearanceView()
    }
    .environment(\.theme, ThemeColor())
    .environment(SettingsViewModel(storage: storage, models: []))
}
#endif
