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
    }

    func flush(_ cache: Cache) {
        Task {
            await viewModel.flush(cache: cache)
            isShowingConfirmation = true
        }
    }

    @ViewBuilder
    var cleanCacheView: some View {
        Button(action: {
            flush(.keepFavoritesAndStatus)
            analytics.track(.buttonTap(
                buttonId: AnalyticsConstants.ButtonID.cleanPosts.id,
                screen: AnalyticsConstants.Screen.settingsPosts.name
            ))
        },
               label: {
            Text("Manter favoritos")
        })
        Button("Limpar tudo", role: .destructive) {
            flush(.cleanAll)
            analytics.track(.buttonTap(
                buttonId: AnalyticsConstants.ButtonID.cleanAllPosts.id,
                screen: AnalyticsConstants.Screen.settingsPosts.name
            ))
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
