import Foundation
@testable import SettingsLibrary
import Testing
import UIKit

@Suite("SocialNetwork Tests")
struct SocialNetworkTests {

    @Test("Should list the networks in the same order as the website")
    func order() {
        #expect(SocialNetwork.allCases.map(\.title) == ["Facebook", "X", "Threads", "Bluesky", "Instagram", "Mastodon"])
    }

    @Test("Should point to a secure MacMagazine profile and have an icon", arguments: SocialNetwork.allCases)
    func profileAndIcon(network: SocialNetwork) throws {
        let url = try #require(URL(string: network.url))

        #expect(url.scheme == "https")
        #expect(url.path().contains("macmagazine"))
        #expect(UIImage(named: network.rawValue, in: .module, with: nil) != nil)
    }
}
