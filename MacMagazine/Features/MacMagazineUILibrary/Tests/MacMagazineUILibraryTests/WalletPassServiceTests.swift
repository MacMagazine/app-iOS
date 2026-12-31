import Foundation
import MacMagazineLibrary
@testable import MacMagazineUILibrary
import Testing

@Suite("WalletPassService Tests")
@MainActor
struct WalletPassServiceTests {

    @Test("fetchPass propagates a network failure")
    func fetchPassNetworkFailure() async {
        let sut = WalletPassService(client: HTTPClient { _ in throw URLError(.notConnectedToInternet) })

        await #expect(throws: URLError.self) {
            _ = try await sut.fetchPass(from: URL(string: "https://macmagazine.com.br/pass.pkpass")!)
        }
    }

    @Test("fetchPass throws when the downloaded data is not a valid pass")
    func fetchPassInvalidData() async {
        let sut = WalletPassService(client: HTTPClient { _ in Data("not a pkpass".utf8) })

        await #expect(throws: (any Error).self) {
            _ = try await sut.fetchPass(from: URL(string: "https://macmagazine.com.br/pass.pkpass")!)
        }
    }
}
