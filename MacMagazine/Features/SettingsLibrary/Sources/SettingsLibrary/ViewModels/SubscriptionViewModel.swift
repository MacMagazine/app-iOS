import Foundation
import MacMagazineAnalytics
import MacMagazineLibrary

@MainActor
@Observable
public final class SubscriptionViewModel {
    enum Status: Equatable {
        case idle
        case loading
        case purchasable(products: [SubscriptionProduct])
        case error(reason: String)
    }

    var isPatrao = false
    private(set) var isValidSubscription = false
    private(set) var status: Status = .idle
    /// What came out of the last purchase or restoration, when there is something to tell.
    private(set) var message: String?
    private(set) var isBusy = false

    var storage: Database?

    var isAdFree: Bool { isPatrao || isValidSubscription }

    /// Whether the subscriptions for sale are about to show up.
    var isLoadingProducts: Bool {
        !isAdFree && service.canPurchase && [.idle, .loading].contains(status)
    }

    private let service: any SubscriptionService
    @ObservationIgnored private var observation: Task<Void, Never>?

    public convenience init() {
        self.init(service: AppStoreSubscriptionService())
    }

    init(service: any SubscriptionService) {
        self.service = service

        let changes = service.changes()
        observation = Task { [weak self] in
            for await _ in changes {
                await self?.refreshEntitlements()
            }
        }
    }

    deinit {
        observation?.cancel()
    }
}

// MARK: - State -

extension SubscriptionViewModel {
    func get() {
        isValidSubscription = storage?.settings?.subscription.isValidSubscription ?? false
        isPatrao = storage?.settings?.subscription.isPatrao ?? false
    }

    func change(isPatrao: Bool) async {
        storage?.update(isPatrao: isPatrao)
        await refreshEntitlements()
    }

    /// The saved date may have come, through iCloud, from a device with another Apple Account in the App Store. That is
    /// why an account that never had a subscription doesn't change it.
    func refreshEntitlements() async {
        if let date = await service.expirationDate(),
           date != storage?.settings?.subscription.expirationDate {
            storage?.update(expirationDate: date)
        }
        isValidSubscription = storage?.settings?.subscription.isValidSubscription ?? false
        if isValidSubscription {
            message = nil
        }
    }
}

// MARK: - App Store -

extension SubscriptionViewModel {
    func loadProducts() async {
        guard service.canPurchase else { return }
        if case .purchasable = status { return }

        status = .loading
        do {
            status = .purchasable(products: try await service.products())
        } catch {
            status = Task.isCancelled ? .idle : .error(reason: error.localizedDescription)
        }
    }

    func purchase(_ product: SubscriptionProduct, analytics: AnalyticsManager) async {
        await perform(analytics: analytics) {
            analytics.track(.purchaseInitiated(productId: product.id, price: product.price))

            switch try await service.purchase(product.id) {
            case .purchased:
                await refreshEntitlements()
            case .pending:
                analytics.track(.purchasePending)
                message = "A compra aguarda aprovação."
            case .cancelled:
                analytics.track(.purchaseCancelled)
            }
        }
    }

    func restore(analytics: AnalyticsManager) async {
        await perform(analytics: analytics) {
            await refreshEntitlements()
            guard !isValidSubscription, try await service.sync() else { return }
            await refreshEntitlements()
            if !isValidSubscription {
                message = "Nenhuma assinatura ativa foi encontrada."
            }
        }
    }

    private func perform(analytics: AnalyticsManager, _ action: () async throws -> Void) async {
        guard !isBusy else { return }
        isBusy = true
        message = nil
        defer { isBusy = false }

        do {
            try await action()
        } catch {
            message = error.localizedDescription
            analytics.track(
                .error(code: "", message: error.localizedDescription, screen: AnalyticsConstants.Screen.settings.name)
            )
        }
    }
}
