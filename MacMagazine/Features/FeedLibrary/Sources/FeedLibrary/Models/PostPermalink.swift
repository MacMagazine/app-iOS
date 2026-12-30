import Foundation
import MacMagazineLibrary

/// Address of a MacMagazine post, in the `/post/<year>/<month>/<day>/<slug>/` format.
///
/// Ignores scheme, `www`, query and fragment, so every variation of a link leads to the same post.
public struct PostPermalink: Equatable, Sendable {
    public let path: String

    let year: String
    let month: String
    let day: String

    public init?(url: URL) {
        guard URLClassifier.classify(url) == .macmagazinePost else { return nil }

        let components = url.path(percentEncoded: true).split(separator: "/").prefix(5).map(String.init)
        guard components.count == 5,
              components[0] == "post",
              components[1...3].allSatisfy({ Int($0) != nil }) else { return nil }

        self.year = components[1]
        self.month = components[2]
        self.day = components[3]
        self.path = "/\(components.joined(separator: "/"))/"
    }

    func matches(_ link: String) -> Bool {
        link.contains(path)
    }
}
