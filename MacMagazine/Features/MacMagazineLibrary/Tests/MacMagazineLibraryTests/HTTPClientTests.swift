import Foundation
@testable import MacMagazineLibrary
import Testing

@Suite("HTTPClient Tests")
struct HTTPClientTests {
    private let address = "https://macmagazine.com.br/feed/"
    private let body = Data("<html>corpo da resposta</html>".utf8)

    private func client(answering status: Int) -> HTTPClient {
        .checkingStatus { [body] request in
            let url = try #require(request.url)
            let response = HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: nil)
            return (body, try #require(response))
        }
    }

    @Test("A successful answer returns its data", arguments: [200, 204, 299])
    func success(status: Int) async throws {
        let url = try #require(URL(string: address))

        #expect(try await client(answering: status).get(url) == body)
    }

    @Test("Any other answer is an error", arguments: [199, 304, 404, 500])
    func failure(status: Int) async throws {
        let url = try #require(URL(string: address))

        await #expect(throws: HTTPError.status(status)) {
            try await client(answering: status).get(url)
        }
    }

    @Test("Connection failures reach the caller")
    func connectionFailure() async throws {
        let url = try #require(URL(string: address))
        let client = HTTPClient.checkingStatus { _ in throw URLError(.timedOut) }

        await #expect(throws: URLError(.timedOut)) {
            try await client.get(url)
        }
    }

    @Test("Requests the address of the endpoint")
    func endpoint() async throws {
        let client = HTTPClient { Data($0.absoluteString.utf8) }

        let data = try await client.get(Endpoint(path: "/mmlive.json"))

        #expect(String(bytes: data, encoding: .utf8) == "https://macmagazine.com.br/mmlive.json")
    }

    @Test("Error messages can be shown to people", arguments: [HTTPError.status(503), .unreadableContent])
    func messages(error: HTTPError) {
        #expect(error.localizedDescription == error.errorDescription)
        #expect(error.localizedDescription.contains("Tente novamente mais tarde."))
    }
}
