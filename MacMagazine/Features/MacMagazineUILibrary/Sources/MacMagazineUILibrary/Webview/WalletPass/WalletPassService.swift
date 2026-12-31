import Foundation
import MacMagazineLibrary
import PassKit

/// Downloads and parses an Apple Wallet pass (`.pkpass`) linked from web content.
///
/// Marked `@MainActor` because `PKPass` is not `Sendable` — parsing it must stay on the
/// same actor as the SwiftUI view that presents `PKAddPassesViewController`.
@MainActor
struct WalletPassService {
    private let client: HTTPClient

    init(client: HTTPClient = .live) {
        self.client = client
    }

    func fetchPass(from url: URL) async throws -> PKPass {
        let data = try await client.get(url)
        return try PKPass(data: data)
    }
}
