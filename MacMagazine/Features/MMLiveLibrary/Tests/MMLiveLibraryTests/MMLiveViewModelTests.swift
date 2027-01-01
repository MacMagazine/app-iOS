import Foundation
import MacMagazineLibrary
@testable import MMLiveLibrary
import Testing

@Suite("MMLiveViewModel Tests")
@MainActor
struct MMLiveViewModelTests {
    private nonisolated static let past = MMLive(inicio: .now.addingTimeInterval(-7_200), fim: .now.addingTimeInterval(-3_600))
    private nonisolated static let current = MMLive(inicio: .now.addingTimeInterval(-3_600), fim: .now.addingTimeInterval(3_600))
    private nonisolated static let next = MMLive(inicio: .now.addingTimeInterval(3_600), fim: .now.addingTimeInterval(7_200))

    private let defaults: UserDefaults
    private let push = MockPushNotification()

    init() throws {
        let suite = "MMLiveTests.\(UUID().uuidString)"
        defaults = try #require(UserDefaults(suiteName: suite))
    }

    private func makeSUT(_ client: HTTPClient) -> MMLiveViewModel {
        let sut = MMLiveViewModel(client: client, defaults: defaults)
        sut.set(pushNotification: push)
        return sut
    }

    private func site(_ event: MMLive) -> HTTPClient {
        let json = #"{"inicio": \#(event.inicio.timeIntervalSince1970), "fim": \#(event.fim.timeIntervalSince1970)}"#
        return HTTPClient { _ in Data(json.utf8) }
    }

    @Test("Should read the event of the site, save it and schedule its notifications")
    func fetchEvent() async {
        let sut = makeSUT(.fixture("live", at: "/mmlive.json"))

        #expect(await !sut.isLive())
        #expect(defaults.savedEvent()?.inicio == Date(timeIntervalSince1970: 1_619_535_300))
        #expect(defaults.savedEvent()?.fim == Date(timeIntervalSince1970: 1_619_535_600))
        #expect(push.notificationSetCount == 1)
    }

    @Test("Should be live only between the start and the end", arguments: [(past, false), (current, true), (next, false)])
    func isLive(event: MMLive, expected: Bool) async {
        #expect(await makeSUT(site(event)).isLive() == expected)
    }

    @Test("Should follow the site even when an older event is saved")
    func siteWinsOverSavedEvent() async {
        defaults.save(event: Self.past)

        #expect(await makeSUT(site(Self.current)).isLive())
        #expect(push.notificationSetCount == 1)
    }

    @Test("Should use the saved event when the site doesn't answer", arguments: [(past, false), (current, true), (next, false)])
    func savedEvent(event: MMLive, expected: Bool) async {
        defaults.save(event: event)

        #expect(await makeSUT(.offline).isLive() == expected)
        #expect(push.notificationSetCount == 0)
    }

    @Test("Should not be live without an answer of the site nor a saved event")
    func nothingKnown() async {
        #expect(await !makeSUT(.offline).isLive())
        #expect(push.notificationSetCount == 0)
    }

    @Test("Should read events saved by earlier versions")
    func earlierVersions() throws {
        let saved = #"{"inicio": 10, "fim": 20, "lastChecked": 30}"#
        defaults.set(Data(saved.utf8), forKey: "mmLive")

        #expect(defaults.savedEvent()?.fim == Date(timeIntervalSinceReferenceDate: 20))
    }
}

// MARK: - Test Doubles

final class MockPushNotification: PushNotificationProtocol {
    private(set) var notificationSetCount = 0

    func setLocalNotification(for event: MMLive) {
        notificationSetCount += 1
    }
}
