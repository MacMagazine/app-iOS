@testable import SearchLibrary
import Testing

@Suite("QueryProcessor Tests")
struct QueryProcessorTests {
    let processor = QueryProcessor()

    @Test("Empty query returns empty intent")
    func emptyQuery() {
        let intent = processor.process("")
        #expect(intent.normalizedTerms.isEmpty)
        #expect(intent.entities.isEmpty)
        #expect(intent.remoteSearchTerm.isEmpty)
    }

    @Test("Simple query tokenizes correctly")
    func simpleQuery() {
        let intent = processor.process("iPhone 17")
        #expect(!intent.normalizedTerms.isEmpty)
        #expect(intent.remoteSearchTerm.contains("iphone") || intent.remoteSearchTerm.contains("iPhone"))
    }

    @Test("Tutorial keyword maps to tutorials category")
    func tutorialCategory() {
        let intent = processor.process("tutorial iPhone")
        #expect(intent.suggestedCategories?.contains(.tutorials) == true)
    }

    @Test("Rumor keyword maps to rumors category")
    func rumorCategory() {
        let intent = processor.process("rumor iPad")
        #expect(intent.suggestedCategories?.contains(.rumors) == true)
    }

    @Test("Review keyword maps to reviews category")
    func reviewCategory() {
        let intent = processor.process("review MacBook")
        #expect(intent.suggestedCategories?.contains(.reviews) == true)
    }

    @Test("Video keyword sets video content type")
    func videoContentType() {
        let intent = processor.process("video Apple Watch")
        #expect(intent.contentTypes.contains(.video))
    }

    @Test("Podcast keyword sets podcast content type")
    func podcastContentType() {
        let intent = processor.process("podcast Apple")
        #expect(intent.contentTypes.contains(.podcast))
    }

    @Test("Recency keyword sets recent sort preference")
    func recencySortPreference() {
        let intent = processor.process("iPhone recente")
        #expect(intent.sortPreference == .recent)
    }

    @Test("Default sort preference is relevance")
    func defaultSortPreference() {
        let intent = processor.process("iPhone 17 Pro Max")
        #expect(intent.sortPreference == .relevance)
    }

    @Test("Multi-word phrase 'como fazer' maps to tutorials category")
    func comoFazerCategory() {
        let intent = processor.process("como fazer backup")
        #expect(intent.suggestedCategories?.contains(.tutorials) == true)
    }

    @Test("The website receives the query as it was typed", arguments: [
        "video recente iPhone", "fones de ouvido", "Como fazer backup", "novos iPhones"
    ])
    func remoteSearchTermIsUntouched(query: String) {
        #expect(processor.process(" \(query) ").remoteSearchTerm == query)
    }

    @Test("A word that only comes from a verb doesn't limit the type of the results")
    func verbFormsAreNotContentTypes() {
        #expect(processor.process("fones de ouvido").contentTypes.isEmpty)
        #expect(processor.process("ouvir entrevista").contentTypes == [.podcast])
    }
}
