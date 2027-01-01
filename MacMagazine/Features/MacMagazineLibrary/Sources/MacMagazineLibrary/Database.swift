import CloudKit
import CoreData
import Foundation
import SwiftData

/// The SwiftData store of the app, of the watch app and of the previews and tests.
@MainActor
public final class Database {
    private let configuration: ModelConfiguration
    private let schema: Schema
    private let logger = AppLogger(category: "Database")

    /// - Important: The store has people's favorites, and it is found by its place. Another `appGroupID` or another
    ///   file name opens an empty store and leaves the favorites behind in the old one.
    public init(
        models: [any PersistentModel.Type],
        appGroupID: String? = nil,
        inMemory: Bool = false
    ) {
        schema = Schema(models)
        configuration = Self.configuration(for: schema, appGroupID: appGroupID, inMemory: inMemory)
    }

    public private(set) lazy var sharedModelContainer: ModelContainer = {
        do {
            return try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            logger.error("Could not open the store: \(error)")
            fatalError("Could not open the store: \(error)")
        }
    }()

    public var context: ModelContext { sharedModelContainer.mainContext }

    public func fetch<T: PersistentModel>(
        _ type: T.Type,
        predicate: Predicate<T>? = nil,
        sortBy: [SortDescriptor<T>] = []
    ) -> [T] {
        (try? context.fetch(FetchDescriptor(predicate: predicate, sortBy: sortBy))) ?? []
    }
}

// MARK: - Store -

extension Database {
    static func configuration(for schema: Schema, appGroupID: String?, inMemory: Bool) -> ModelConfiguration {
        if inMemory {
            return ModelConfiguration(schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        }
        if let appGroupID,
           let folder = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupID) {
            return ModelConfiguration(
                schema: schema,
                url: folder.appendingPathComponent("default.store"),
                cloudKitDatabase: .automatic
            )
        }
        return ModelConfiguration(schema: schema, cloudKitDatabase: .automatic)
    }
}

// MARK: - iCloud -

extension Database {
    /// Yields after records arrive from iCloud. Imports come in bursts, so the ones that pile up count as one.
    public func imports() -> AsyncStream<Void> {
        let (stream, continuation) = AsyncStream.makeStream(of: Void.self, bufferingPolicy: .bufferingNewest(1))
        let listener = Task { [logger] in
            let events = NotificationCenter.default
                .notifications(named: NSPersistentCloudKitContainer.eventChangedNotification)
                .compactMap(CloudEvent.init)
            for await event in events {
                if let error = event.error {
                    logger.error("iCloud: \(error)")
                }
                if event.isFinishedImport {
                    continuation.yield()
                }
            }
        }
        continuation.onTermination = { _ in listener.cancel() }
        return stream
    }
}

struct CloudEvent: Sendable {
    let isFinishedImport: Bool
    let error: String?

    init(type: NSPersistentCloudKitContainer.EventType, endDate: Date?, succeeded: Bool, error: (any Error)?) {
        isFinishedImport = type == .import && endDate != nil && succeeded
        self.error = error.map(Self.reason)
    }

    /// When iCloud refuses one record it cancels the whole batch, and only the refused one tells the reason.
    private static func reason(of error: any Error) -> String {
        let refused = (error as? CKError)?.partialErrorsByItemID?.values
            .first { ($0 as? CKError)?.code != .batchRequestFailed }
        return (refused ?? error).localizedDescription
    }

    init?(_ notification: Notification) {
        let key = NSPersistentCloudKitContainer.eventNotificationUserInfoKey
        guard let event = notification.userInfo?[key] as? NSPersistentCloudKitContainer.Event else { return nil }
        self.init(type: event.type, endDate: event.endDate, succeeded: event.succeeded, error: event.error)
    }
}
