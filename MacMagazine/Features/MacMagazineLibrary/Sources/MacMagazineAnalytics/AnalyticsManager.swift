import Combine
import Foundation
import MacMagazineLibrary
import UIKit

/// Reports what happens in the app, along with the session it belongs to.
@MainActor
public final class AnalyticsManager: ObservableObject {
    struct Session {
        let id = UUID().uuidString
        var start = Date.now
    }

    /// Firebase refuses longer texts.
    static let textLimit = 100

    private let service: AnalyticsService
    private let logger = AppLogger(category: "Analytics")
    private var session: Session? = Session()
    private var eventSequence = 0

    public init(service: AnalyticsService = .firebase) {
        self.service = service

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(didBecomeActive),
            name: UIApplication.didBecomeActiveNotification,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(willResignActive),
            name: UIApplication.willResignActiveNotification,
            object: nil
        )
    }

    public func track(_ event: AnalyticsEvent) {
        eventSequence += 1
        send(event)
    }
}

// MARK: - Session -

extension AnalyticsManager {
    /// The first events of a launch come before the app is active, so they already belong to the session that starts here.
    /// Firebase reports the start by itself and refuses a `session_start` that comes from the app.
    func startSession(at date: Date = .now) {
        var session = session ?? Session()
        session.start = date
        self.session = session
    }

    func endSession(at date: Date = .now) {
        guard let session else { return }
        send(.sessionEnd(duration: date.timeIntervalSince(session.start)))
        self.session = nil
        eventSequence = 0
    }

    @objc
    private func didBecomeActive() {
        startSession()
    }

    @objc
    private func willResignActive() {
        endSession()
    }
}

// MARK: - Sending -

private extension AnalyticsManager {
    func send(_ event: AnalyticsEvent) {
        let details = event.parameters.mapValues { value in
            (value as? String).map { String($0.prefix(Self.textLimit)) } ?? value
        }
        let common: [String: any Sendable] = [
            "session_id": session?.id ?? "",
            "event_sequence": eventSequence,
            "timestamp": Date.now.formatted(.iso8601),
            "platform": "iOS"
        ]
        service.send(event.name, common.merging(details) { current, _ in current })

        let description = details.sorted { $0.key < $1.key }.map { "\($0.key): \($0.value)" }.joined(separator: ", ")
        logger.debug("\(event.name) [\(description)]")
    }
}
