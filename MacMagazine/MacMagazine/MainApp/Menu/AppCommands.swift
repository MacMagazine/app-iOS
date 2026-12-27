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
            if let url = URL(string: "https://macmagazine.com.br") {
                Link("MacMagazine na Web", destination: url)
            }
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

    private var news: [News] { target?.viewModel.settingsViewModel.news ?? [] }
    private var social: [Social] { target?.viewModel.settingsViewModel.social ?? [] }

    var body: some View {
        Button("Voltar") { target?.content.page.current?.goBack?() }
            .keyboardShortcut("[")
            .disabled(target?.content.page.current?.goBack == nil)

        Divider()

        ForEach(Array(news.enumerated()), id: \.element) { index, section in
            item(section.rawValue, destination: section, position: index + 1)
        }

        Divider()

        ForEach(Array(social.enumerated()), id: \.element) { index, section in
            item(section.rawValue, destination: section, position: news.count + index + 1)
        }

        if target?.viewModel.settingsViewModel.isLive == true {
            Divider()
            item(AppTabs.live.rawValue, destination: AppTabs.live, position: nil)
        }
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

enum MenuShortcut {
    /// Only nine sections fit the number keys: ⌘0 is the actual size zoom.
    static func section(at position: Int?) -> KeyboardShortcut? {
        guard let position, (1...9).contains(position) else { return nil }
        return KeyboardShortcut(KeyEquivalent(Character("\(position)")))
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
        Button("Copiar Link") { UIPasteboard.general.url = url }
            .keyboardShortcut("c", modifiers: [.command, .shift])
            .disabled(url == nil)
        Button("Abrir no Navegador") {
            if let url { UIApplication.shared.open(url) }
        }
        .keyboardShortcut("o", modifiers: [.command, .shift])
        .disabled(url == nil)
    }
}
