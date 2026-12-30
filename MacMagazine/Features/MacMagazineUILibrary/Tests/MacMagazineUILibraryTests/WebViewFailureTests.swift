import Foundation
@testable import MacMagazineUILibrary
import Testing
@preconcurrency import WebKit

@Suite("WebViewFailure Tests")
struct WebViewFailureTests {

    // MARK: - Classification

    @Test("Should classify connectivity URL errors as connection failures",
          arguments: [
            URLError.Code.notConnectedToInternet,
            .networkConnectionLost,
            .dataNotAllowed,
            .internationalRoamingOff,
            .timedOut,
            .cannotFindHost,
            .cannotConnectToHost,
            .dnsLookupFailed
          ])
    func connectivityErrors(code: URLError.Code) {
        #expect(WebViewFailure(URLError(code)) == .connection)
    }

    @Test("Should unwrap the underlying error of a failed provisional navigation")
    func unwrapsNavigationError() {
        let error = WebPage.NavigationError.failedProvisionalNavigation(URLError(.notConnectedToInternet))

        #expect(WebViewFailure(error) == .connection)
    }

    @Test("Should classify bridged NSURLErrorDomain errors as connection failures")
    func bridgedNSError() {
        let nsError = NSError(domain: NSURLErrorDomain, code: NSURLErrorNotConnectedToInternet)

        #expect(WebViewFailure(WebPage.NavigationError.failedProvisionalNavigation(nsError)) == .connection)
    }

    @Test("Should classify non-connectivity failures as unknown")
    func unknownErrors() {
        #expect(WebViewFailure(URLError(.badServerResponse)) == .unknown)
        #expect(WebViewFailure(WebPage.NavigationError.invalidURL) == .unknown)
        #expect(WebViewFailure(WebPage.NavigationError.pageClosed) == .unknown)
        #expect(WebViewFailure(NSError(domain: "other", code: NSURLErrorNotConnectedToInternet)) == .unknown)
    }

    // MARK: - Copy

    @Test("Should never expose technical error text to the user",
          arguments: [WebViewFailure.connection, .unknown, .walletPass])
    func friendlyCopy(failure: WebViewFailure) {
        let text = failure.title + failure.message

        #expect(!failure.title.isEmpty)
        #expect(!failure.message.isEmpty)
        #expect(!text.contains("NavigationError"))
        #expect(!text.contains("WebKit"))
    }

    @Test("Should use distinct copy for connection and unknown failures")
    func distinctCopy() {
        #expect(WebViewFailure.connection.title != WebViewFailure.unknown.title)
        #expect(WebViewFailure.connection.message != WebViewFailure.unknown.message)
    }
}
