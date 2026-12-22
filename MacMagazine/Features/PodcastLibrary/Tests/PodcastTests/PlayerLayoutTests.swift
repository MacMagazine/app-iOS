@testable import PodcastLibrary
import Testing

@Suite("PlayerLayout Tests")
struct PlayerLayoutTests {

    @Test("Should lift the controls by the full amount on tall screens")
    func tallScreen() {
        #expect(PlayerLayout.bottomSpacing(forHeight: 860) == 80)
    }

    @Test("Should keep only the minimum room on short screens")
    func shortScreen() {
        #expect(PlayerLayout.bottomSpacing(forHeight: 600) == 16)
        #expect(PlayerLayout.bottomSpacing(forHeight: 0) == 16)
    }

    @Test("Should scale the room between the two limits")
    func intermediateScreen() {
        #expect(PlayerLayout.bottomSpacing(forHeight: 710) == 42)
    }
}
