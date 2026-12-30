import SwiftUI

public enum MenuShortcut {
    /// Number keys follow the order of the sections: from ⌘1 to ⌘9 and, as ⌘0 is the actual size zoom, from ⌥⌘1 on.
    public static func section(at position: Int?) -> KeyboardShortcut? {
        guard let position, (1...18).contains(position) else { return nil }
        let digit = KeyEquivalent(Character("\((position - 1) % 9 + 1)"))
        return KeyboardShortcut(digit, modifiers: position > 9 ? [.command, .option] : .command)
    }
}
