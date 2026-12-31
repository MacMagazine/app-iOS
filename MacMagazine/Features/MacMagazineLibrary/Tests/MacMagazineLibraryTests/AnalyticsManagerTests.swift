import Foundation
@testable import MacMagazineAnalytics
import Testing

@Suite("AnalyticsManager Tests")
@MainActor
struct AnalyticsManagerTests {
    @MainActor
    final class Recorder {
        private(set) var events: [(name: String, parameters: [String: any Sendable])] = []

        var service: AnalyticsService {
            AnalyticsService { [weak self] name, parameters in
                self?.events.append((name, parameters))
            }
        }

        func text(_ key: String, at index: Int = 0) -> String? { events[index].parameters[key] as? String }
        func number(_ key: String, at index: Int = 0) -> Int? { events[index].parameters[key] as? Int }
    }

    // MARK: - Names and parameters

    struct Report: Sendable {
        let event: AnalyticsEvent
        let name: String
        let keys: [String]
    }

    @Test("The reports of Firebase depend on these names", arguments: [
        Report(event: .appOpen, name: "app_open", keys: []),
        Report(event: .sessionEnd(duration: 1), name: "session_end", keys: ["duration_seconds"]),
        Report(event: .screenView("Busca"), name: "screen_view", keys: ["screen_name"]),
        Report(event: .buttonTap(buttonId: "share", screen: "Busca"), name: "button_tap", keys: ["button_id", "screen_name"]),
        Report(event: .searchPerformed(query: "ipad", resultsCount: 2), name: "search", keys: ["results_count", "search_term"]),
        Report(event: .itemSelected(itemId: "1", itemType: "news", position: 0), name: "select_content", keys: ["content_type", "item_id", "position"]),
        Report(event: .orderChanged(name: "tab_order", items: ["Busca"]), name: "generic_data_tab_order", keys: ["generic_data_tab_order"]),
        Report(event: .purchaseInitiated(productId: "a", price: "1"), name: "inapp_begin", keys: ["item_id", "price"]),
        Report(event: .purchaseInitiated(productId: "a", price: nil), name: "inapp_begin", keys: ["item_id"]),
        Report(event: .purchaseCancelled, name: "inapp_cancelled", keys: []),
        Report(event: .purchasePending, name: "inapp_pending", keys: []),
        Report(event: .purchaseCompleted(productId: "a", revenue: "1"), name: "in_app_purchase", keys: ["transaction_id", "value"]),
        Report(event: .error(code: "", message: "x", screen: "Busca"), name: "error_occurred", keys: ["error_code", "error_message", "screen_name"])
    ])
    func names(report: Report) {
        #expect(report.event.name == report.name)
        #expect(report.event.parameters.keys.sorted() == report.keys)
    }

    @Test("Every event carries the common parameters")
    func commonParameters() throws {
        let recorder = Recorder()
        let sut = AnalyticsManager(service: recorder.service)
        sut.startSession()

        sut.track(.screenView("Busca"))

        #expect(recorder.text("session_id")?.isEmpty == false)
        #expect(recorder.number("event_sequence") == 1)
        #expect(recorder.text("platform") == "iOS")
        #expect(recorder.text("screen_name") == "Busca")
        let timestamp = try #require(recorder.text("timestamp"))
        #expect(ISO8601DateFormatter().date(from: timestamp) != nil)
    }

    @Test("The order of the tabs is sent as text, which Firebase accepts")
    func order() {
        let recorder = Recorder()
        let sut = AnalyticsManager(service: recorder.service)

        sut.track(.orderChanged(name: "tab_order", items: ["Notícias", "Ofertas"]))

        #expect(recorder.text("generic_data_tab_order") == "Notícias, Ofertas")
    }

    @Test("Long texts are cut at the limit of Firebase")
    func longText() {
        let recorder = Recorder()
        let sut = AnalyticsManager(service: recorder.service)

        sut.track(.searchPerformed(query: String(repeating: "a", count: 150), resultsCount: 0))

        #expect(recorder.text("search_term")?.count == AnalyticsManager.textLimit)
        #expect(recorder.number("results_count") == 0)
    }

    // MARK: - Session

    @Test("The end of a session tells how long it lasted")
    func sessionEnd() {
        let recorder = Recorder()
        let sut = AnalyticsManager(service: recorder.service)
        let start = Date(timeIntervalSince1970: 1_000)

        sut.startSession(at: start)
        sut.track(.appOpen)
        sut.endSession(at: start.addingTimeInterval(30))

        #expect(recorder.events.map(\.name) == ["app_open", "session_end"])
        #expect(recorder.events[1].parameters["duration_seconds"] as? Double == 30)
        #expect(recorder.text("session_id", at: 0) == recorder.text("session_id", at: 1))
    }

    @Test("The events of the launch belong to the session that starts right after them")
    func eventsBeforeTheStart() {
        let recorder = Recorder()
        let sut = AnalyticsManager(service: recorder.service)
        let start = Date(timeIntervalSince1970: 1_000)

        sut.track(.appOpen)
        sut.startSession(at: start)
        sut.track(.screenView("Busca"))
        sut.endSession(at: start.addingTimeInterval(5))

        #expect(recorder.text("session_id", at: 0)?.isEmpty == false)
        #expect(recorder.text("session_id", at: 0) == recorder.text("session_id", at: 1))
        #expect((0...1).map { recorder.number("event_sequence", at: $0) } == [1, 2])
        #expect(recorder.events[2].parameters["duration_seconds"] as? Double == 5)
    }

    @Test("Each session has its own identifier and count")
    func newSession() {
        let recorder = Recorder()
        let sut = AnalyticsManager(service: recorder.service)

        sut.startSession()
        sut.track(.appOpen)
        sut.endSession()
        sut.startSession()
        sut.track(.appOpen)

        #expect(recorder.events.map(\.name) == ["app_open", "session_end", "app_open"])
        #expect(recorder.number("event_sequence", at: 2) == 1)
        #expect(recorder.text("session_id", at: 0) != recorder.text("session_id", at: 2))
    }

    @Test("A session only ends once")
    func endTwice() {
        let recorder = Recorder()
        let sut = AnalyticsManager(service: recorder.service)

        sut.endSession()
        sut.endSession()

        #expect(recorder.events.map(\.name) == ["session_end"])
    }
}
