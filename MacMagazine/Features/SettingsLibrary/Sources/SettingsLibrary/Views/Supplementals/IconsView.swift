import MacMagazineAnalytics
import MacMagazineLibrary
import SwiftUI

struct IconsView: View {
    @EnvironmentObject private var analytics: AnalyticsManager
    @Environment(\.theme) private var theme: ThemeColor
    @Environment(SettingsViewModel.self) private var settingsViewModel
    @State private var viewModel = IconsViewModel()

    var body: some View {
        if UIApplication.shared.supportsAlternateIcons {
            Section {
                optionsView
            } header: {
                headerView
            }

            .alert("Não foi possível trocar o ícone.",
                   isPresented: Binding(get: { viewModel.error },
                                        set: { value in viewModel.error = value })) {
                Button("Ok", role: .cancel) {
                    analytics.track(
                        .error(code: "", message: "failed changing icon", screen: AnalyticsConstants.Screen.settingsAppearance.name)
                    )
                }
            }

            .task {
                viewModel.storage = settingsViewModel.storage
                viewModel.get()
            }
        }
    }
}

private extension IconsView {
    var headerView: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Ícone")
                .font(.headline)
            Text("Personalize o ícone do aplicativo")
                .font(.caption)
        }
        .foregroundColor(theme.text.terciary.color)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    var optionsView: some View {
        HStack(alignment: .top, spacing: 16) {
            ForEach(IconType.allCases, id: \.self) { type in
                Button(action: {
                    guard viewModel.icon != type else { return }
                    analytics.track(.buttonTap(
                        buttonId: AnalyticsConstants.ButtonID.icon(type.rawValue).id,
                        screen: AnalyticsConstants.Screen.settingsAppearance.name
                    ))
                    Task { await viewModel.change(type) }
                }, label: {
                    VStack(spacing: 8) {
                        Image(type.rawValue, bundle: .module)
                            .resizable()
                            .scaledToFit()
                            .frame(maxWidth: 80)
                            .overlay(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .stroke(
                                        viewModel.icon == type ? (theme.button.primary.color ?? .blue) : .secondary.opacity(0.3),
                                        lineWidth: viewModel.icon == type ? 2 : 0.5
                                    )
                            )
                            .shadow(color: viewModel.icon == type ? (theme.button.primary.color?.opacity(0.3) ?? .blue.opacity(0.3)) : .clear, radius: 8, x: 0, y: 4)

                        if viewModel.icon == type {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 16))
                                .foregroundColor(theme.button.primary.color ?? .blue)
                        }
                    }
                })
                .buttonStyle(.plain)
                .scaleEffect(viewModel.icon == type ? 1.05 : 1)
                .animation(.spring(response: 0.3, dampingFraction: 0.7), value: viewModel.icon)
                .accessibilityLabel(type.accessibilityText)
                .accessibilityAddTraits(viewModel.icon == type ? .isSelected : [])
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
    }
}

#if DEBUG

#Preview {
    let storage = Database(models: [SettingsDB.self], inMemory: true)

    List {
        IconsView()
    }
    .environment(\.theme, ThemeColor())
    .environment(SettingsViewModel(storage: storage, models: []))
}
#endif
