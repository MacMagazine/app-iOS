import JavaScriptCore
@testable import MacMagazineUILibrary
import Testing

@Suite("Page scale script Tests")
struct PageScaleScriptTests {
    private func page(viewport: String) -> String {
        """
        var viewport = \(viewport), added = 0;
        var document = {
          querySelector: function() { return viewport; },
          createElement: function() { return {}; },
          head: { appendChild: function(element) { viewport = element; added += 1; } }
        };
        """
    }

    @Test("Scale should replace the one of the page and let its width follow", arguments: [0.75, 1, 1.3])
    func replacesViewport(level: Double) throws {
        let context = try #require(JSContext())
        context.evaluateScript(page(viewport: "{ content: 'width=device-width, initial-scale=1.0' }"))
        context.evaluateScript(MMWebViewUserScripts.pageScaleSource(level: level))

        let content = try #require(context.evaluateScript("viewport.content")?.toString())
        #expect(content.hasPrefix("initial-scale=\(level),"))
        #expect(!content.contains("width="))
        #expect(context.evaluateScript("added")?.toInt32() == 0)
    }

    @Test("A page without a viewport should get a single one, with the latest scale")
    func addsViewportOnce() throws {
        let context = try #require(JSContext())
        context.evaluateScript(page(viewport: "null"))
        context.evaluateScript(MMWebViewUserScripts.pageScaleSource(level: 1.3))
        context.evaluateScript(MMWebViewUserScripts.pageScaleSource(level: 1.5))

        #expect(context.evaluateScript("viewport.name")?.toString() == "viewport")
        #expect(context.evaluateScript("viewport.content")?.toString()?.hasPrefix("initial-scale=1.5,") == true)
        #expect(context.evaluateScript("added")?.toInt32() == 1)
    }
}
