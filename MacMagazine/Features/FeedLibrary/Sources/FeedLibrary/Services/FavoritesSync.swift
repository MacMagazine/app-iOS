import Foundation
import MacMagazineLibrary
import StorageLibrary
import SwiftData
import WatchConnectivity

/// The part of `WCSession` used to send the favorites.
protocol FavoritesSession {
    var canSend: Bool { get }
    func updateApplicationContext(_ applicationContext: [String: Any]) throws
}

/// Keeps the favorite posts of the iPhone and the Apple Watch the same.
///
/// Each side sends its whole list whenever it changes. The system holds only the latest one and
/// delivers it when the other app runs, so nothing is lost while the devices are apart.
@MainActor
public final class FavoritesSync: NSObject {
    enum Key {
        static let favorites = "favorites"
        static let sentAt = "sentAt"
    }

    private let storage: Database
    private let session: (any FavoritesSession)?
    private let logger = AppLogger(category: "FavoritesSync")
    private var lastSent: [FavoriteRecord]?
    private var isSendScheduled = false

    public convenience init(storage: Database) {
        self.init(storage: storage, session: WCSession.isSupported() ? WCSession.default : nil)
    }

    init(storage: Database, session: (any FavoritesSession)?) {
        self.storage = storage
        self.session = session
        super.init()
    }

    public func start() {
        guard let session else { return }
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(contextDidSave),
            name: ModelContext.didSave,
            object: nil
        )
        if let session = session as? WCSession {
            session.delegate = self
            session.activate()
        }
    }

    /// Saves come in bursts while the feed is stored, so they are answered once, after the last one.
    public func sendIfNeeded() {
        guard session != nil, !isSendScheduled else { return }
        isSendScheduled = true
        Task {
            isSendScheduled = false
            send()
        }
    }

    @objc
    private nonisolated func contextDidSave() {
        Task { @MainActor in sendIfNeeded() }
    }

    func receive(_ data: Data) {
        do {
            storage.merge(favorites: try [FavoriteRecord](compressed: data))
        } catch {
            logger.error(error.localizedDescription)
        }
    }
}

private extension FavoritesSync {
    func send() {
        guard let session, session.canSend else { return }

        let records = storage.favoriteRecords()
        guard records != lastSent else { return }

        do {
            // The date makes each list unique, as the system ignores one equal to the last it delivered.
            try session.updateApplicationContext([
                Key.favorites: records.compressed(),
                Key.sentAt: Date.now
            ])
            lastSent = records
        } catch {
            logger.error(error.localizedDescription)
        }
    }

    func resend() {
        lastSent = nil
        sendIfNeeded()
    }
}

// MARK: - WCSessionDelegate -

extension FavoritesSync: WCSessionDelegate {
    public nonisolated func session(
        _ session: WCSession,
        activationDidCompleteWith activationState: WCSessionActivationState,
        error: (any Error)?
    ) {
        guard activationState == .activated else { return }
        Task { @MainActor in resend() }
    }

    public nonisolated func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        guard let data = applicationContext[Key.favorites] as? Data else { return }
        Task { @MainActor in receive(data) }
    }

    #if os(watchOS)
    /// The system may only find the iPhone app some time after the session is activated.
    public nonisolated func sessionCompanionAppInstalledDidChange(_ session: WCSession) {
        Task { @MainActor in resend() }
    }
    #else
    public nonisolated func sessionWatchStateDidChange(_ session: WCSession) {
        Task { @MainActor in resend() }
    }

    public nonisolated func sessionDidBecomeInactive(_ session: WCSession) {}

    /// Happens when switching to another Apple Watch.
    public nonisolated func sessionDidDeactivate(_ session: WCSession) {
        session.activate()
    }
    #endif
}

extension WCSession: FavoritesSession {
    var canSend: Bool {
        guard activationState == .activated else { return false }
        #if os(iOS)
        return isPaired && isWatchAppInstalled
        #else
        return isCompanionAppInstalled
        #endif
    }
}
