@testable import MacMagazineUILibrary
import Testing
import WebKit

@Suite("Caption over photo script Tests")
@MainActor
struct CaptionOverPhotoScriptTests {
    /// The header of a post, with the rules the site applies to it.
    private func post(textSize: Double) -> String {
        """
        <!DOCTYPE html>
        <html><head><style>
          html { font-size: \(textSize)px; }
          body { margin: 0; line-height: 1.5; }
          figure { margin: 0; }
          img { display: block; }
          .cs-entry__header figcaption {
            position: relative; margin: 20px 0 -48px; top: 25px; left: 15px; font-size: .65rem;
          }
          .cs-entry__post-media:not(:first-child) { margin-top: 3rem; }
        </style></head><body><div class="cs-entry__header">
          <h1>Título</h1>
          <figcaption class="cs-entry__caption-text">Divulgação</figcaption>
          <figure class="cs-entry__post-media"><img width="300" height="200"></figure>
        </div></body></html>
        """
    }

    @Test("Caption should stay just below the top of the photo at any text size", arguments: [12, 16, 20.8, 35.2])
    func captionStaysInsidePhoto(textSize: Double) async throws {
        let page = WebPage()
        for try await _ in page.load(html: post(textSize: textSize)) {}
        _ = try await page.callJavaScript(MMWebViewUserScripts.captionOverPhotoSource)

        let distance = try await page.callJavaScript("""
            var top = function(selector) { return document.querySelector(selector).getBoundingClientRect().top; };
            return top('.cs-entry__caption-text') - top('img');
            """) as? Double
        #expect(abs(try #require(distance) - 10) < 1)
    }
}
