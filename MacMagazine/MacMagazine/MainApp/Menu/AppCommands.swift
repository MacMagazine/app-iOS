import MacMagazineLibrary
import MacMagazineUILibrary
import PodcastLibrary
import SettingsLibrary
import SwiftUI
import UIKit

/// Menu bar of the app on the Mac and on the iPad.
struct AppCommands: Commands {
    private var target: MenuTarget? { AppMenu.shared.target }

    var body: some Commands {
        CommandGroup(replacing: .appSettings) {
            Button("Ajustes…", action: openSettings)
                .keyboardShortcut(",")
        }
        CommandGroup(after: .pasteboard) {
            Button("Buscar no MacMagazine…") { target?.search?() }
                .keyboardShortcut("f")
                .disabled(target == nil)
        }
        CommandGroup(replacing: .sidebar) {
            SidebarButton(target: target)
        }
        CommandGroup(replacing: .toolbar) {
            ContentButtons(content: target?.content)
            Divider()
            ZoomButtons(zoom: .shared)
        }
        CommandMenu("Ir") {
            SectionButtons(target: target)
        }
        CommandMenu("Post") {
            PostButtons(content: target?.content)
        }
        CommandMenu("Podcast") {
            PodcastMenuButtons(player: target?.player)
        }
        CommandGroup(replacing: .help) {
            HelpMenuButtons()
        }
    }

    private func openSettings() {
        if ProcessInfo.processInfo.isiOSAppOnMac {
            SettingsWindow.open()
        } else {
            target?.navigate?(AppTabs.settings)
        }
    }
}

// MARK: - Visualizar -

private struct SidebarButton: View {
    let target: MenuTarget?

    var body: some View {
        Button(target?.isSidebarVisible == true ? "Ocultar Barra Lateral" : "Mostrar Barra Lateral") {
            target?.toggleSidebar?()
        }
        .keyboardShortcut("s", modifiers: [.command, .control])
        .disabled(target?.isSidebarVisible == nil)
    }
}

private struct ContentButtons: View {
    let content: ContentActions?

    var body: some View {
        Button("Atualizar") {
            guard let refresh = content?.refresh.current else { return }
            Task { await refresh() }
        }
        .keyboardShortcut("r")
        .disabled(content?.refresh.current == nil)

        Button(content?.favoritesFilter.current?.isOn == true ? "Ocultar Favoritos" : "Mostrar Favoritos") {
            content?.favoritesFilter.current?.toggle()
        }
        .keyboardShortcut("f", modifiers: [.command, .shift])
        .disabled(content?.favoritesFilter.current == nil)
    }
}

private struct ZoomButtons: View {
    let zoom: ContentZoom

    var body: some View {
        Button("Tamanho Real", action: zoom.reset)
            .keyboardShortcut("0")
            .disabled(zoom.isActualSize)
        Button("Ampliar", action: zoom.increase)
            .keyboardShortcut("+")
            .disabled(!zoom.canIncrease)
        Button("Reduzir", action: zoom.decrease)
            .keyboardShortcut("-")
            .disabled(!zoom.canDecrease)
    }
}

// MARK: - Ir -

private struct SectionButtons: View {
    let target: MenuTarget?

    private var settings: SettingsViewModel? { target?.viewModel.settingsViewModel }
    private var tabs: [AppTabs] { (settings?.tabs ?? []).filter { !items(of: $0).isEmpty } }

    var body: some View {
        Button("Voltar") { target?.content.page.current?.goBack?() }
            .keyboardShortcut("[")
            .disabled(target?.content.page.current?.goBack == nil)

        ForEach(tabs, id: \.self) { tab in
            Section(tab.rawValue) {
                ForEach(Array(items(of: tab).enumerated()), id: \.element.title) { index, element in
                    item(element.title, destination: element.destination, position: firstPosition(of: tab) + index)
                }
            }
        }

        if target?.viewModel.settingsViewModel.isLive == true {
            Divider()
            item(AppTabs.live.rawValue, destination: AppTabs.live, position: nil)
        }
    }

    /// Same order as the sidebar, which people can change in the settings.
    private func items(of tab: AppTabs) -> [(title: String, destination: any CaseIterable & Equatable)] {
        switch tab {
        case .news: (settings?.news ?? []).map { ($0.rawValue, $0) }
        case .offers: OffersSection.allCases.map { ($0.rawValue, $0) }
        case .social: (settings?.social ?? []).map { ($0.rawValue, $0) }
        default: []
        }
    }

    private func firstPosition(of tab: AppTabs) -> Int {
        tabs.prefix { $0 != tab }.reduce(1) { $0 + items(of: $1).count }
    }

    private func item(
        _ title: String,
        destination: any CaseIterable & Equatable,
        position: Int?
    ) -> some View {
        Toggle(title, isOn: Binding(
            get: { target?.selectedSection == title },
            set: { _ in target?.navigate?(destination) }
        ))
        .keyboardShortcut(MenuShortcut.section(at: position))
    }
}

// MARK: - Post -

private struct PostButtons: View {
    let content: ContentActions?

    private var favorite: ContentToggle? { content?.favoritePost.current }
    private var page: ContentPage? { content?.page.current }
    private var url: URL? { page?.url }

    var body: some View {
        Button(favorite?.isOn == true ? "Remover dos Favoritos" : "Adicionar aos Favoritos") {
            favorite?.toggle()
        }
        .keyboardShortcut("d")
        .disabled(favorite == nil)

        Divider()

        Button("Compartilhar…") {
            if let page { SharePresenter.present(url: page.url, title: page.title) }
        }
        .keyboardShortcut("i", modifiers: [.command, .shift])
        .disabled(page == nil)
        Button("Copiar link") { UIPasteboard.general.url = url }
            .keyboardShortcut("c", modifiers: [.command, .shift])
            .disabled(url == nil)
        Button("Abrir no navegador") {
            if let url { UIApplication.shared.open(url) }
        }
        .keyboardShortcut("o", modifiers: [.command, .shift])
        .disabled(url == nil)
    }
}
