import Foundation
import MacMagazineLibrary

extension HTTPClient {
    static let offline = HTTPClient { _ in throw URLError(.notConnectedToInternet) }

    /// Answers requests to `path` with a JSON file of the test bundle.
    static func fixture(_ name: String, at path: String = "/feed/") -> HTTPClient {
        let file = Bundle.module.url(forResource: name, withExtension: "json")
        return HTTPClient { url in
            guard let file, url.path() == path else { throw URLError(.fileDoesNotExist) }
            return try Data(contentsOf: file)
        }
    }
}
