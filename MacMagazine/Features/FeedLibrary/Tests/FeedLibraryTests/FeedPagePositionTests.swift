import FeedLibrary
import Testing

@Suite("FeedPagePosition Tests")
struct FeedPagePositionTests {

    @Test(
        "Should start the dots over at every ten posts",
        arguments: [
            (index: 0, page: 1, dotIndex: 0),
            (index: 9, page: 1, dotIndex: 9),
            (index: 10, page: 2, dotIndex: 0),
            (index: 25, page: 3, dotIndex: 5)
        ]
    )
    func startsOver(index: Int, page: Int, dotIndex: Int) {
        let sut = FeedPagePosition(index: index, total: 40)

        #expect(sut.page == page)
        #expect(sut.dotIndex == dotIndex)
        #expect(sut.dotCount == 10)
    }

    @Test("Should show only the remaining posts on the last page")
    func showsRemainingPosts() {
        #expect(FeedPagePosition(index: 11, total: 13).dotCount == 3)
    }

    @Test("Should stay on the last post when the list gets shorter")
    func clampsIndex() {
        #expect(FeedPagePosition(index: 35, total: 20) == FeedPagePosition(index: 19, total: 20))
    }

    @Test("Should have no dots without posts")
    func handlesEmptyList() {
        #expect(FeedPagePosition(index: 0, total: 0).dotCount == 0)
    }
}
