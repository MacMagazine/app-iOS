import CoreGraphics
import JavaScriptCore
@testable import MacMagazineUILibrary
import Testing

@Suite("Held tap Tests")
struct WebViewHeldTapTests {
    /// A page scrolled by 2000 points with the link to the comments at 2600...2650 of the document.
    private let page = """
    var clicks = 0;
    var link = {
      getBoundingClientRect: function() { return { left: 20, right: 380, top: 600, bottom: 650 }; },
      click: function() { clicks += 1; }
    };
    var window = { scrollX: 0, scrollY: 2000 };
    var document = { querySelectorAll: function() { return hasLink ? [link] : []; } };
    """

    @Test("A tap should be held only while the page moves at its end", arguments: [
        (false, 2_239, true),
        (true, 2_393, true),
        (true, 2_225, true),
        (true, 2_170, true),
        (true, 1_000, false),
        (false, 2_225, false),
        (false, 2_170, false)
    ])
    func isHeld(isDecelerating: Bool, offset: CGFloat, expected: Bool) {
        #expect(WebViewHeldTap.isHeld(isDecelerating: isDecelerating, offset: offset, endOffset: 2_225) == expected)
    }

    @Test("The touched area should reach what stops under the finger when the page settles")
    func touchedArea() {
        let point = CGPoint(x: 200, y: 2_752)
        #expect(WebViewHeldTap.touchedArea(at: point, offset: 2_047, endOffset: 1_986) ==
                CGRect(x: 200, y: 2_691, width: 0, height: 61))
        #expect(WebViewHeldTap.touchedArea(at: point, offset: 1_940, endOffset: 1_986) ==
                CGRect(x: 200, y: 2_752, width: 0, height: 0))
    }

    @Test("A held tap should click the comments only when it is over them", arguments: [
        (200.0, 2_625.0, 0.0, 1),
        (200.0, 2_640.0, 60.0, 1),
        (200.0, 2_560.0, 30.0, 0),
        (200.0, 2_700.0, 0.0, 0),
        (5.0, 2_625.0, 0.0, 0)
    ])
    func clicksComments(horizontal: Double, vertical: Double, height: Double, expected: Int) throws {
        #expect(try clicks(in: CGRect(x: horizontal, y: vertical, width: 0, height: height), hasLink: true) == expected)
    }

    @Test("A held tap should do nothing on a page without comments")
    func pageWithoutComments() throws {
        #expect(try clicks(in: CGRect(x: 200, y: 2_625, width: 0, height: 0), hasLink: false) == 0)
    }

    private func clicks(in area: CGRect, hasLink: Bool) throws -> Int {
        let context = try #require(JSContext())
        context.evaluateScript("var hasLink = \(hasLink);")
        context.evaluateScript(page)
        context.evaluateScript(MMWebViewUserScripts.clickCommentsSource(in: area))
        #expect(context.exception == nil)
        return Int(try #require(context.evaluateScript("clicks")).toInt32())
    }
}
