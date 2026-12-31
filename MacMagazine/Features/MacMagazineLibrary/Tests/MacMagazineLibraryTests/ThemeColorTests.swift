@testable import MacMagazineLibrary
import Testing
import UIKit

@Suite("ThemeColor Tests")
struct ThemeColorTests {

    @Test("Every color of the theme is in the asset catalog")
    func colorsExist() {
        let theme = ThemeColor()
        let names = [
            theme.main.background, theme.main.navigation, theme.main.tint,
            theme.secondary.background, theme.tertiary.background,
            theme.text.primary, theme.text.secondary, theme.text.terciary,
            theme.button.primary, theme.button.secondary, theme.button.terciary, theme.button.destructive,
            theme.web.background, theme.progress.background
        ]

        for name in names {
            #expect(UIColor(named: name, in: .module, compatibleWith: nil) != nil, "\(name)")
        }
    }
}
