import MacMagazineLibrary
@testable import NewsLibrary
import Testing

@Suite("Array<String>.toNewsCategory Tests")
struct ArrayExtensionsTests {

    @Test("Should map every category by its filterKey", arguments: NewsCategory.allCases)
    func mapsFilterKey(category: NewsCategory) {
        #expect([category.filterKey].toNewsCategory == [category])
    }

    @Test("Should map every category by its rawValue", arguments: NewsCategory.allCases)
    func mapsRawValue(category: NewsCategory) {
        #expect([category.rawValue].toNewsCategory == [category])
    }

    @Test("Should drop unknown keys")
    func dropsUnknownKeys() {
        let result = ["NewsCategoryNews", "Unknown", ""].toNewsCategory

        #expect(result == [.news])
    }

    @Test("Should remove duplicates while keeping first-seen order")
    func removesDuplicatesKeepingOrder() {
        let result = ["NewsCategoryReviews", "Destaques", "Reviews", "NewsCategoryHighlights"].toNewsCategory

        #expect(result == [.reviews, .highlights])
    }

    @Test("Should return an empty array for empty input")
    func emptyInput() {
        #expect([String]().toNewsCategory.isEmpty)
    }
}
