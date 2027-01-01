import Foundation
import MacMagazineAnalytics
import MacMagazineLibrary
import StoreKit

final class AppStoreSubscriptionService: SubscriptionService {
    private static let productIDs = ["MMASSINATURAMENSAL", "MMASSINATURAANUAL"]

    private let logger = AppLogger(category: "Subscription")
    private var loaded: [Product] = []

    var canPurchase: Bool { AppStore.canMakePayments }

    func products() async throws -> [SubscriptionProduct] {
        loaded = try await Product.products(for: Self.productIDs).sorted { $0.price < $1.price }
        return loaded.map(SubscriptionProduct.init)
    }

    func purchase(_ productID: String) async throws -> PurchaseOutcome {
        guard let product = loaded.first(where: { $0.id == productID }) else {
            throw Product.PurchaseError.productUnavailable
        }

        do {
            switch try await product.purchase() {
            case let .success(result):
                let transaction = try result.payloadValue
                AnalyticsService.report(transaction)
                await transaction.finish()
                return .purchased
            case .pending: return .pending
            case .userCancelled: return .cancelled
            @unknown default: return .cancelled
            }
        } catch StoreKitError.userCancelled {
            return .cancelled
        }
    }

    func expirationDate() async -> Date? {
        var dates: [Date] = []
        for productID in Self.productIDs {
            guard let result = await Transaction.latest(for: productID),
                  case let .verified(transaction) = result,
                  !transaction.isUpgraded,
                  let date = await endDate(of: transaction) else { continue }
            dates.append(date)
        }
        return dates.max()
    }

    func sync() async throws -> Bool {
        do {
            try await AppStore.sync()
            return true
        } catch StoreKitError.userCancelled {
            return false
        }
    }

    func changes() -> AsyncStream<Void> {
        let (stream, continuation) = AsyncStream.makeStream(of: Void.self, bufferingPolicy: .bufferingNewest(1))
        let listener = Task { [logger] in
            for await result in Transaction.updates {
                switch result {
                case let .verified(transaction):
                    await transaction.finish()
                    continuation.yield()
                case let .unverified(transaction, error):
                    logger.error("Transaction of \(transaction.productID) refused: \(error.localizedDescription)")
                }
            }
        }
        continuation.onTermination = { _ in listener.cancel() }
        return stream
    }
}

private extension AppStoreSubscriptionService {
    func endDate(of transaction: Transaction) async -> Date? {
        if let revocationDate = transaction.revocationDate {
            return revocationDate
        }
        // While the App Store tries again to charge a renewal, the subscription goes on.
        guard let status = await transaction.subscriptionStatus,
              status.state == .inGracePeriod,
              case let .verified(renewal) = status.renewalInfo,
              let gracePeriod = renewal.gracePeriodExpirationDate else {
            return transaction.expirationDate
        }
        return gracePeriod
    }
}

private extension SubscriptionProduct {
    init(_ product: Product) {
        self.init(
            id: product.id,
            description: product.description,
            price: product.displayPrice,
            period: product.subscription.map {
                SubscriptionPeriodText.describe(value: $0.subscriptionPeriod.value, unit: $0.subscriptionPeriod.unit)
            }
        )
    }
}
