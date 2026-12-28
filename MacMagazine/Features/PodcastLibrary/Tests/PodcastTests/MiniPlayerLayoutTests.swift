import CoreGraphics
@testable import PodcastLibrary
import Testing

@Suite("MiniPlayerLayout Tests")
struct MiniPlayerLayoutTests {
    @Test("Player should keep the same distance from the edge with or without a home indicator",
          arguments: [0, 8, 20] as [CGFloat])
    func distanceFromEdge(safeArea: CGFloat) {
        #expect(safeArea + MiniPlayerLayout.bottomPadding(forSafeArea: safeArea) == 20)
    }

    @Test("A safe area taller than the margin should not add any padding")
    func tallSafeArea() {
        #expect(MiniPlayerLayout.bottomPadding(forSafeArea: 34) == 0)
    }
}
