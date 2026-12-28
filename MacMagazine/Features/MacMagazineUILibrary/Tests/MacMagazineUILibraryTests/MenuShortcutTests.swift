@testable import MacMagazineUILibrary
import SwiftUI
import Testing

@Suite("Menu shortcut Tests")
struct MenuShortcutTests {
    @Test("Sections should follow the number keys, adding ⌥ once they run out", arguments: [
        (1, "1", EventModifiers.command),
        (9, "9", EventModifiers.command),
        (10, "1", EventModifiers([.command, .option])),
        (12, "3", EventModifiers([.command, .option]))
    ])
    func section(position: Int, key: Character, modifiers: EventModifiers) {
        #expect(MenuShortcut.section(at: position) == KeyboardShortcut(KeyEquivalent(key), modifiers: modifiers))
    }

    @Test("Items out of the sequence should have no shortcut", arguments: [Int?.none, 0, 19])
    func noShortcut(position: Int?) {
        #expect(MenuShortcut.section(at: position) == nil)
    }
}
