import CoreGraphics
@testable import MacMagazineUILibrary
import Testing

@Suite("Mac window Tests")
@MainActor
struct MacWindowTests {
    @Test("Content should move up only by the part of the title bar the app does not need", arguments: [
        (CGFloat(71), true, CGFloat(-69)),
        (71, false, -25)
    ])
    func additionalTop(systemTop: CGFloat, buttonsShareRow: Bool, expected: CGFloat) {
        let inset = MacWindowInsets.additionalTop(systemTop: systemTop, buttonsShareRow: buttonsShareRow)
        #expect(inset == expected)
    }

    @Test("Without a title bar over the content, nothing should move", arguments: [CGFloat(0), 20], [true, false])
    func noTitleBar(systemTop: CGFloat, buttonsShareRow: Bool) {
        #expect(MacWindowInsets.additionalTop(systemTop: systemTop, buttonsShareRow: buttonsShareRow) == 0)
    }

    @Test("Only windows with a title bar that still pushes the content down should change", arguments: [
        (UInt(15), true),
        (32_783, false),
        (0, false)
    ])
    func needsExtendedContent(styleMask: UInt, expected: Bool) {
        #expect(MacTitleBar.needsExtendedContent(styleMask: styleMask) == expected)
    }

    @Test("Full screen should be told apart from a window that fills the screen", arguments: [
        (UInt(32_783), false),
        (49_167, true),
        (0, false)
    ])
    func isFullScreen(styleMask: UInt, expected: Bool) {
        #expect(MacFullScreen.isFullScreen(styleMask: styleMask) == expected)
    }

    @Test("Only the settings window should have a name of its own in the Window menu")
    func windowTitles() {
        #expect(MacWindowOptions.main.title == nil)
        #expect(MacWindowOptions.settings.title == "Ajustes")
    }

    @Test("App window should be matched to its scaled down Mac window", arguments: [
        (CGSize(width: 1330, height: 998), CGSize(width: 1024, height: 768), true),
        (CGSize(width: 620, height: 780), CGSize(width: 478, height: 601), true),
        (CGSize(width: 620, height: 780), CGSize(width: 1024, height: 768), false),
        (CGSize(width: 620, height: 780), .zero, false)
    ])
    func haveSameProportions(size: CGSize, other: CGSize, expected: Bool) {
        #expect(MacTitleBar.haveSameProportions(size, other) == expected)
    }

    @Test("Window should be centered in the area free of menu bar and Dock, on any screen", arguments: [
        (CGRect(x: 0, y: 0, width: 2056, height: 1290), CGPoint(x: 789, y: 345)),
        (CGRect(x: 2056, y: 80, width: 1920, height: 1000), CGPoint(x: 2777, y: 280))
    ])
    func centeredOrigin(area: CGRect, expected: CGPoint) {
        #expect(MacWindowPlacement.centeredOrigin(of: CGSize(width: 478, height: 600), in: area) == expected)
    }

    @Test("Larger content should get proportionally less room when picking a layout", arguments: [
        (CGFloat(1), CGFloat(1300)),
        (1.3, 1000)
    ])
    func layoutWidth(factor: CGFloat, expected: CGFloat) {
        #expect(ContentScale.layoutWidth(for: 1300, factor: factor) == expected)
    }

    @Test("Content should keep its size on iPhone and iPad")
    func contentScaleOutsideMac() {
        #expect(ContentScale.factor == 1)
    }

    @Test("First window should follow the screen size, up to a limit", arguments: [
        (CGSize(width: 2056, height: 1290), CGSize(width: 1542, height: 1120)),
        (CGSize(width: 1470, height: 890), CGSize(width: 1103, height: 783)),
        (CGSize(width: 3840, height: 2100), CGSize(width: 1680, height: 1120))
    ])
    func initialSize(screen: CGSize, expected: CGSize) {
        #expect(MacWindowPlacement.initialSize(in: CGRect(origin: .zero, size: screen)) == expected)
    }

    @Test("Window should be told only when the position of its buttons changes")
    func stateChanges() {
        let state = MacWindowState()
        var changes = 0
        state.onChange = { changes += 1 }

        state.buttonsShareRow = true
        state.buttonsShareRow = true
        state.buttonsShareRow = false

        #expect(changes == 2)
    }

    @Test("The default button should sit in the bottom trailing corner in both coordinate systems", arguments: [
        (false, CGFloat(20)),
        (true, CGFloat(550))
    ])
    func defaultButtonFrame(isFlipped: Bool, expectedY: CGFloat) {
        let frame = MacDefaultButton.frame(
            for: CGSize(width: 50, height: 30),
            in: CGRect(x: 0, y: 0, width: 400, height: 600),
            isFlipped: isFlipped
        )
        #expect(frame == CGRect(x: 304, y: expectedY, width: 76, height: 30))
    }

    @Test("A long title should widen the default button")
    func defaultButtonGrows() {
        let frame = MacDefaultButton.frame(
            for: CGSize(width: 120, height: 30),
            in: CGRect(x: 0, y: 0, width: 400, height: 600),
            isFlipped: false
        )
        #expect(frame.width == 120)
        #expect(frame.maxX == 380)
    }
}
