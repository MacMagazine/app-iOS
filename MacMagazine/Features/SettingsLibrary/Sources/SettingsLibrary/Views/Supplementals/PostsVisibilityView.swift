import AnalyticsLibrary
import MacMagazineLibrary
import SwiftUI
import UIComponentsLibrary

struct PostsVisibilityView: View {
    @EnvironmentObject private var analytics: AnalyticsManager
    @Environment(\.theme) private var theme: ThemeColor
    @Environment(SettingsViewModel.self) private var settingsViewModel
    @Environment(SessionState.self) private var sessionState
    @State private var viewModel = PostsVisibilityViewModel()
    @State private var isPresenting = false
    @State private var isShowingConfirmation = false
    @State private var isConfirmingReset = false

    var body: some View {
        cleanPosts
        .task {
            viewModel.set(
                storage: settingsViewModel.storage,
                models: settingsViewModel.models,
                sessionState: sessionState
            )
        }
    }
}

private extension PostsVisibilityView {
    var cleanPosts: some View {
        Section {
            Button(action: {
                isPresenting.toggle()
                analytics.track(.buttonTap(
                    buttonId: AnalyticsConstants.ButtonID.cleanPostsOptions.id,
                    screen: AnalyticsConstants.Screen.settingsPosts.name
                ))
            },
                   label: {
                Text("Limpar cache do app")
                    .foregroundStyle(theme.main.tint.color ?? .blue)
            })
        }
        .confirmationDialog("Selecione uma opção",
                            isPresented: $isPresenting,
                            titleVisibility: .visible) {
            cleanCacheView
        }
        .alert("Cache limpo", isPresented: $isShowingConfirmation) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("O conteúdo do app está sendo baixado novamente.")
        }
        .alert("Redefinir ajustes do app?", isPresented: $isConfirmingReset) {
            Button("Redefinir", role: .destructive) {
                flush(.reset)
                analytics.track(.buttonTap(
                    buttonId: AnalyticsConstants.ButtonID.cleanAllPosts.id,
                    screen: AnalyticsConstants.Screen.settingsPosts.name
                ))
            }
            Button("Cancelar", role: .cancel) {}
        } message: {
            Text("""
            Isso apaga favoritos, personalização de abas, buscas recentes e preferências, \
            e leva você de volta à tela inicial do app. Sua assinatura é mantida.
            """)
        }
    }

    func flush(_ cache: Cache) {
        Task {
            await viewModel.flush(cache: cache)
            if cache == .clearLocal {
                isShowingConfirmation = true
            }
        }
    }

    @ViewBuilder
    var cleanCacheView: some View {
        Button("Limpar cache local") {
            flush(.clearLocal)
            analytics.track(.buttonTap(
                buttonId: AnalyticsConstants.ButtonID.cleanPosts.id,
                screen: AnalyticsConstants.Screen.settingsPosts.name
            ))
        }
        Button("Redefinir ajustes do app", role: .destructive) {
            isConfirmingReset = true
        }
    }
}

#if DEBUG
import StorageLibrary

#Preview {
    let storage = Database(models: [SettingsDB.self], inMemory: true)

    NavigationStack {
        List {
            PostsVisibilityView()
        }
    }
    .environment(\.theme, ThemeColor())
    .environment(SettingsViewModel(storage: storage, models: []))
    .environment(SessionState())
}
#endif
