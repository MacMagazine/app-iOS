import JavaScriptCore
@testable import MacMagazineUILibrary
import Testing

@Suite("Post zoom script Tests")
struct PostZoomScriptTests {
    /// Just enough of a page: the style of the script wins over the size picked by the site while it has content.
    private let page = """
    var siteSize = 16, style = null;
    var document = {
      documentElement: { appendChild: function(element) { style = element; } },
      createElement: function() { return { textContent: '' }; },
      getElementById: function() { return style; }
    };
    function appliedSize() {
      var match = style && style.textContent.match(/font-size: ([0-9.]+)px/);
      return match ? parseFloat(match[1]) : siteSize;
    }
    function getComputedStyle() { return { fontSize: appliedSize() + 'px' }; }
    """

    @Test("Zoom should scale the text size of the site", arguments: [0.75, 1, 1.5])
    func scalesText(level: Double) throws {
        let context = try #require(JSContext())
        context.evaluateScript(page)
        context.evaluateScript(MMWebViewUserScripts.zoomSource(level: level))
        #expect(context.evaluateScript("appliedSize()")?.toDouble() == 16 * level)
    }

    @Test("Zoom should not accumulate and should follow the size the site picks later")
    func appliesAgain() throws {
        let context = try #require(JSContext())
        context.evaluateScript(page)
        context.evaluateScript(MMWebViewUserScripts.zoomSource(level: 1.5))
        context.evaluateScript("siteSize = 20")
        context.evaluateScript(MMWebViewUserScripts.zoomSource(level: 1.5))
        #expect(context.evaluateScript("appliedSize()")?.toDouble() == 30)
    }
}
