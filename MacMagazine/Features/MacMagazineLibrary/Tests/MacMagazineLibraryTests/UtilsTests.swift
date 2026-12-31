import Foundation
@testable import MacMagazineLibrary
import Testing

@Suite("Utils Tests")
struct UtilsTests {
    @Test("On iPhone and iPad pages should only see the name of the app")
    func userAgent() {
        #expect(Utils.userAgent(onMac: false) == "/MacMagazine")
    }

    @Test("On a Mac pages should see Safari, for YouTube, and still find the name of the app, for the site")
    func userAgentOnMac() {
        let userAgent = Utils.userAgent(onMac: true)

        #expect(userAgent.hasPrefix(Utils.safariUserAgent))
        #expect(userAgent.hasSuffix("/MacMagazine"))
    }

    @Test("Safari on a Mac should be recognized by its version, engine and system")
    func safariUserAgent() {
        #expect(Utils.safariUserAgent.contains("Macintosh; Intel Mac OS X"))
        #expect(Utils.safariUserAgent.contains(/Version\/\d+\.\d+ Safari\/605\.1\.15$/))
    }

    @Test("Version and build come from the running bundle")
    func versionAndBuild() {
        let info = Bundle.main.infoDictionary

        #expect(Utils.appVersion == info?["CFBundleShortVersionString"] as? String)
        #expect(Utils.appBuild == info?["CFBundleVersion"] as? String)
    }
}
