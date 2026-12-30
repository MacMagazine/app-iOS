@testable import MacMagazineLibrary
import Testing

@Suite("Push preference")
struct PushPreferenceTests {
    @Test("A denied permission wins over the saved choice", arguments: [nil, "all_posts", "featured_posts"])
    func deniedPermission(saved: String?) {
        #expect(PushPreference(saved: saved, status: .denied) == .none)
    }

    @Test("The saved choice is used when the permission is not denied")
    func savedChoice() {
        #expect(PushPreference(saved: "featured_posts", status: .authorized) == .featured)
        #expect(PushPreference(saved: "none", status: .authorized) == .none)
    }

    @Test("Falls back to every post without a valid saved choice", arguments: [nil, "", "unknown"])
    func fallback(saved: String?) {
        #expect(PushPreference(saved: saved, status: .authorized) == .all)
    }
}
