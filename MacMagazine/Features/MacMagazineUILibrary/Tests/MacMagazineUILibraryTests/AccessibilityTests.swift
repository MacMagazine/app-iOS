@testable import MacMagazineUILibrary
import Testing
import WebKit

@Suite("Accessibility Tests")
@MainActor
struct AccessibilityTests {

    @Test("Announces the state the favorite button changes to", arguments: [
        (false, "Favoritado."),
        (true, "Não favoritado.")
    ])
    func favoriteAnnouncement(wasFavorite: Bool, expected: String) {
        #expect(FavoriteButton.announcement(wasFavorite: wasFavorite) == expected)
    }

    @Test("The favorite option of the menus says what the tap does")
    func favoriteMenuTitle() {
        #expect(FavoriteButton.menuTitle(favorite: true) == "Remover favorito")
        #expect(FavoriteButton.menuTitle(favorite: false) == "Favoritar")
    }

    @Test("Hides the site's off-canvas menu along with its header")
    func siteHeaderScriptHidesOffCanvasMenu() {
        #expect(MMWebViewUserScripts.hideSiteHeader.source.contains(".cs-offcanvas"))
    }

    @Test("Spells a duration with numbers so VoiceOver inflects it", arguments: [
        ("1:00:37", "1 hora e 37 segundos"),
        ("55:05", "55 minutos e 5 segundos"),
        ("07:00", "7 minutos"),
        ("45", "45 segundos")
    ])
    func spokenDuration(text: String, expected: String) {
        #expect(text.spokenDuration == expected)
    }

    @Test("Keeps text that is not a duration", arguments: ["", "abc", "1:2:3:4"])
    func spokenDurationFallback(text: String) {
        #expect(text.spokenDuration == text)
    }
}
