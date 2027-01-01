import CoreGraphics
@testable import MacMagazineUILibrary
import SwiftUI
import Testing

@Suite("Mac window Tests")
@MainActor
struct MacWindowTests {
    @Test("Content should move up only by the part of the title bar the app does not need", arguments: [
        (CGFloat(71), true, CGFloat(-67)),
        (71, false, -21)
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

    @Test("Lists should have wider margins on a Mac, within limits, and keep theirs elsewhere", arguments: [
        (CGFloat(300), true, CGFloat(4)),
        (1_600, true, 32),
        (4_000, true, 56),
        (1_600, false, 0)
    ])
    func contentMargin(width: CGFloat, isOnMac: Bool, expected: CGFloat) {
        #expect(abs(ContentMargin.extra(for: width, isOnMac: isOnMac) - expected) < 0.01)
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

    @Test("The default button should be after the content in both coordinate systems", arguments: [
        (false, CGFloat(600), CGFloat(20)),
        (true, CGFloat(600), CGFloat(550)),
        (false, CGFloat(700), CGFloat(-80)),
        (true, CGFloat(700), CGFloat(650)),
        (false, CGFloat(500), CGFloat(120))
    ])
    func defaultButtonFrame(isFlipped: Bool, contentEnd: CGFloat, expectedY: CGFloat) {
        let frame = MacDefaultButton.frame(
            for: CGSize(width: 50, height: 30),
            in: CGRect(x: 0, y: 0, width: 400, height: 600),
            isFlipped: isFlipped,
            contentEnd: contentEnd
        )
        #expect(frame == CGRect(x: 304, y: expectedY, width: 76, height: 30))
    }

    @Test("A long title should widen the default button")
    func defaultButtonGrows() {
        let frame = MacDefaultButton.frame(
            for: CGSize(width: 120, height: 30),
            in: CGRect(x: 0, y: 0, width: 400, height: 600),
            isFlipped: false,
            contentEnd: 600
        )
        #expect(frame.width == 120)
        #expect(frame.maxX == 380)
    }

    @Test("The end of the content should move up while scrolling, whatever the height of the window", arguments: [
        (CGFloat(-50), CGFloat(600), CGFloat(1_116)),
        (CGFloat(466), CGFloat(600), CGFloat(600)),
        (CGFloat(-50), CGFloat(300), CGFloat(1_116))
    ])
    func visibleEnd(offset: CGFloat, containerHeight: CGFloat, expected: CGFloat) {
        let geometry = ScrollGeometry(
            contentOffset: CGPoint(x: 0, y: offset),
            contentSize: CGSize(width: 400, height: 1_000),
            contentInsets: EdgeInsets(top: 50, leading: 0, bottom: 66, trailing: 0),
            containerSize: CGSize(width: 400, height: containerHeight)
        )
        #expect(geometry.visibleEnd == expected)
    }

    @Test("Fitting height should add the insets, whatever the scroll position and the current height", arguments: [
        (CGFloat(-50), CGFloat(600)), (CGFloat(200), CGFloat(300))
    ])
    func fittingHeight(offset: CGFloat, containerHeight: CGFloat) {
        let geometry = ScrollGeometry(
            contentOffset: CGPoint(x: 0, y: offset),
            contentSize: CGSize(width: 400, height: 700.5),
            contentInsets: EdgeInsets(top: 50, leading: 0, bottom: 66, trailing: 0),
            containerSize: CGSize(width: 400, height: containerHeight)
        )
        #expect(geometry.fittingHeight == 817)
    }

    @Test("The top of the window should stay unless the bottom would leave the screen", arguments: [
        (CGFloat(500), CGFloat(400)),
        (800, 100),
        (900, 50),
        (1_300, -150)
    ])
    func windowHeight(height: CGFloat, expectedY: CGFloat) {
        let frame = MacWindowHeight.frame(
            CGRect(x: 10, y: 300, width: 478, height: 600),
            withHeight: height,
            in: CGRect(x: 0, y: 50, width: 1_470, height: 1_100)
        )
        #expect(frame == CGRect(x: 10, y: expectedY, width: 478, height: height))
    }

    @Test("The window should change height gradually, without moving its top", arguments: [
        (CGFloat(0), CGFloat(600)), (0.5, 700), (1, 800)
    ])
    func windowHeightSteps(progress: CGFloat, expectedHeight: CGFloat) {
        let frame = MacWindowHeight.interpolate(
            from: CGRect(x: 10, y: 300, width: 478, height: 600),
            to: CGRect(x: 10, y: 100, width: 478, height: 800),
            progress: progress
        )
        #expect(frame.height == expectedHeight)
        #expect(frame.maxY == 900)
    }

    @Test("Tool tips should follow the scale of the window in both coordinate systems", arguments: [
        (false, CGRect(x: 77, y: 1_001, width: 38.5, height: 38.5)),
        (true, CGRect(x: 77, y: 38.5, width: 38.5, height: 38.5))
    ])
    func toolTipArea(isFlipped: Bool, expected: CGRect) {
        let area = MacToolTips.appKitRect(
            of: CGRect(x: 100, y: 50, width: 50, height: 50),
            in: CGSize(width: 2_000, height: 1_400),
            contentSize: CGSize(width: 1_540, height: 1_078),
            isFlipped: isFlipped
        )

        #expect(abs(area.minX - expected.minX) < 0.01)
        #expect(abs(area.minY - expected.minY) < 0.01)
        #expect(abs(area.width - expected.width) < 0.01)
        #expect(abs(area.height - expected.height) < 0.01)
    }

    @Test("A window without size should not produce a tool tip area")
    func toolTipAreaWithoutWindow() {
        let area = MacToolTips.appKitRect(
            of: CGRect(x: 0, y: 0, width: 10, height: 10),
            in: .zero,
            contentSize: .zero,
            isFlipped: false
        )

        #expect(area == .zero)
    }

    @Test("Only the main window should have the material of the sidebar")
    func sidebarMaterial() {
        #expect(MacWindowOptions.main.hasSidebar)
        #expect(!MacWindowOptions.settings.hasSidebar)
    }

    @Test("The Mac window should have a theme of its own only when the app does", arguments: [
        (ColorScheme.light, "NSAppearanceNameAqua"),
        (ColorScheme.dark, "NSAppearanceNameDarkAqua"),
        (nil, nil)
    ])
    func windowTheme(colorScheme: ColorScheme?, expected: String?) {
        #expect(MacAppearance.name(for: colorScheme) == expected)
    }
}
