import Foundation

struct SubscriptionProduct: Identifiable, Equatable, Sendable {
    let id: String
    let description: String
    let price: String
    let period: String?
}

enum PurchaseOutcome: Equatable, Sendable {
    case purchased
    /// Someone else has to approve it, as in Ask to Buy.
    case pending
    case cancelled
}

@MainActor
protocol SubscriptionService: AnyObject {
    var canPurchase: Bool { get }

    func products() async throws -> [SubscriptionProduct]
    func purchase(_ productID: String) async throws -> PurchaseOutcome

    /// When the subscription of this Apple Account ends, or ended. It is `nil` if the account never had one.
    func expirationDate() async -> Date?

    /// Asks the App Store for purchases that are missing here. It may ask for a password, and is `false` if the person gives up.
    func sync() async throws -> Bool

    /// Tells about renewals, refunds and purchases that didn't come from `purchase(_:)`.
    func changes() -> AsyncStream<Void>
}
