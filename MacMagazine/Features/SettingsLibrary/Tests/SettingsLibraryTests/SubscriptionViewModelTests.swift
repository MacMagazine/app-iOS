import Foundation
import MacMagazineAnalytics
import MacMagazineLibrary
@testable import SettingsLibrary
import Testing

@MainActor
final class FakeSubscriptionService: SubscriptionService {
    struct Failure: LocalizedError {
        var errorDescription: String? { "Sem conexão" }
    }

    var canPurchase = true
    var catalog: Result<[SubscriptionProduct], Failure> = .success([.monthly])
    var outcome: Result<PurchaseOutcome, Failure> = .success(.purchased)
    var expiration: Date?
    var expirationAfterSync: Date?
    var expirationAfterPurchase: Date?
    var isSyncAccepted = true

    private(set) var productRequests = 0
    private(set) var purchases: [String] = []
    private(set) var syncs = 0
    let (stream, continuation) = AsyncStream.makeStream(of: Void.self)

    func products() async throws -> [SubscriptionProduct] {
        productRequests += 1
        return try catalog.get()
    }

    func purchase(_ productID: String) async throws -> PurchaseOutcome {
        purchases.append(productID)
        let outcome = try outcome.get()
        expiration = expirationAfterPurchase ?? expiration
        return outcome
    }

    func expirationDate() async -> Date? { expiration }

    func sync() async throws -> Bool {
        syncs += 1
        expiration = expirationAfterSync ?? expiration
        return isSyncAccepted
    }

    func changes() -> AsyncStream<Void> { stream }
}

extension SubscriptionProduct {
    static let monthly = SubscriptionProduct(
        id: "MMASSINATURAMENSAL", description: "Assinatura mensal", price: "R$ 1,00", period: "1 mês"
    )
}

@Suite("SubscriptionViewModel Tests")
@MainActor
struct SubscriptionViewModelTests {
    private let service = FakeSubscriptionService()
    private let storage = Database(models: [SettingsDB.self], inMemory: true)
    private let sut: SubscriptionViewModel
    private let nextMonth = Date.now.addingTimeInterval(30 * 86_400)
    private let nextYear = Date.now.addingTimeInterval(365 * 86_400)
    private let yesterday = Date.now.addingTimeInterval(-86_400)

    init() {
        sut = SubscriptionViewModel(service: service)
        sut.storage = storage
    }

    private var savedDate: Date? { storage.settings?.subscription.expirationDate }

    private func makeAnalytics(_ record: @escaping @MainActor @Sendable (String) -> Void = { _ in }) -> AnalyticsManager {
        AnalyticsManager(service: AnalyticsService { name, _ in record(name) })
    }

    // MARK: - get()

    @Test("Reading the subscription should not create a record")
    func getDoesNotPersist() {
        sut.get()

        #expect(storage.settings == nil)
        #expect(!sut.isAdFree)
    }

    @Test("Should read a saved subscription without changing it")
    func getReadsSavedSubscription() {
        storage.update(expirationDate: nextMonth)
        let modifiedAt = storage.settings?.modifiedAt

        sut.get()

        #expect(sut.isValidSubscription)
        #expect(storage.settings?.modifiedAt == modifiedAt)
    }

    // MARK: - isLoadingProducts

    @Test("Should be loading until the products arrive or fail", arguments: [true, false])
    func loadingProducts(isAvailable: Bool) async {
        if !isAvailable { service.catalog = .failure(.init()) }
        #expect(sut.isLoadingProducts)

        await sut.loadProducts()

        #expect(!sut.isLoadingProducts)
    }

    @Test("Should not be loading when there is nothing to buy")
    func nothingToLoad() {
        service.canPurchase = false
        #expect(!sut.isLoadingProducts)

        service.canPurchase = true
        sut.isPatrao = true
        #expect(!sut.isLoadingProducts)
    }

    // MARK: - refreshEntitlements()

    @Test("Should save the expiry date of the App Store without loading the products")
    func refreshSavesDate() async {
        service.expiration = nextMonth

        await sut.refreshEntitlements()

        #expect(savedDate == nextMonth)
        #expect(sut.isValidSubscription)
        #expect(service.productRequests == 0)
    }

    @Test("Should bring forward a saved date that is later than the one of the App Store")
    func refreshShortensDate() async {
        storage.update(expirationDate: nextYear)
        service.expiration = nextMonth

        await sut.refreshEntitlements()

        #expect(savedDate == nextMonth)
        #expect(sut.isValidSubscription)
    }

    @Test("Should show ads again when the subscription ended or was refunded")
    func refreshEndsSubscription() async {
        storage.update(expirationDate: nextYear)
        sut.get()
        service.expiration = yesterday

        await sut.refreshEntitlements()

        #expect(!sut.isValidSubscription)
        #expect(storage.settings?.subscription.removeAds == false)
    }

    @Test("Should keep the saved date when this account never had a subscription")
    func refreshKeepsDateFromAnotherDevice() async {
        storage.update(expirationDate: nextMonth)

        await sut.refreshEntitlements()

        #expect(savedDate == nextMonth)
        #expect(sut.isValidSubscription)
    }

    @Test("Should not write again a date that is already saved")
    func refreshSkipsSameDate() async {
        storage.update(expirationDate: nextMonth)
        let modifiedAt = storage.settings?.modifiedAt
        service.expiration = nextMonth

        await sut.refreshEntitlements()

        #expect(storage.settings?.modifiedAt == modifiedAt)
    }

    @Test("Should follow renewals and refunds while the app is open")
    func changes() async {
        service.expiration = nextMonth
        service.continuation.yield()

        for _ in 0..<1_000 where !sut.isValidSubscription { await Task.yield() }

        #expect(sut.isValidSubscription)
    }

    // MARK: - Patrão

    @Test("Should go back to the subscription of the App Store after logging out as patrão")
    func logoutKeepsSubscription() async {
        service.expiration = nextMonth
        await sut.change(isPatrao: true)
        #expect(storage.settings?.subscription.isPatrao == true)

        await sut.change(isPatrao: false)

        #expect(storage.settings?.subscription.isPatrao == false)
        #expect(savedDate == nextMonth)
        #expect(sut.isValidSubscription)
    }

    // MARK: - loadProducts()

    @Test("Should load the products once")
    func loadProducts() async {
        await sut.loadProducts()
        await sut.loadProducts()

        #expect(sut.status == .purchasable(products: [.monthly]))
        #expect(service.productRequests == 1)
    }

    @Test("Should tell why the products didn't load, and try again the next time")
    func loadProductsFailure() async {
        service.catalog = .failure(.init())
        await sut.loadProducts()
        #expect(sut.status == .error(reason: "Sem conexão"))

        service.catalog = .success([.monthly])
        await sut.loadProducts()
        #expect(sut.status == .purchasable(products: [.monthly]))
    }

    @Test("Should not offer products where purchases are not allowed")
    func purchasesNotAllowed() async {
        service.canPurchase = false

        await sut.loadProducts()

        #expect(sut.status == .idle)
        #expect(service.productRequests == 0)
    }

    // MARK: - purchase()

    @Test("Should remove the ads after a purchase, until the date of the App Store")
    func purchase() async {
        service.expirationAfterPurchase = nextMonth

        await sut.purchase(.monthly, analytics: makeAnalytics())

        #expect(service.purchases == ["MMASSINATURAMENSAL"])
        #expect(savedDate == nextMonth)
        #expect(sut.isValidSubscription)
        #expect(sut.message == nil)
        #expect(!sut.isBusy)
    }

    struct UnfinishedPurchase: Sendable {
        let outcome: Result<PurchaseOutcome, FakeSubscriptionService.Failure>
        let event: String
        let message: String?
    }

    @Test("Should report and explain purchases that don't go through", arguments: [
        UnfinishedPurchase(outcome: .success(.pending), event: "inapp_pending", message: "A compra aguarda aprovação."),
        UnfinishedPurchase(outcome: .success(.cancelled), event: "inapp_cancelled", message: nil),
        UnfinishedPurchase(outcome: .failure(.init()), event: "error_occurred", message: "Sem conexão")
    ])
    func unfinishedPurchase(_ purchase: UnfinishedPurchase) async {
        var events: [String] = []
        service.outcome = purchase.outcome

        await sut.purchase(.monthly, analytics: makeAnalytics { events.append($0) })

        #expect(events == ["inapp_begin", purchase.event])
        #expect(sut.message == purchase.message)
        #expect(!sut.isValidSubscription)
        #expect(!sut.isBusy)
    }

    // MARK: - restore()

    @Test("Should restore a known subscription without asking the App Store")
    func restoreKnown() async {
        service.expiration = nextMonth

        await sut.restore(analytics: makeAnalytics())

        #expect(sut.isValidSubscription)
        #expect(service.syncs == 0)
    }

    @Test("Should restore a subscription that only the App Store knows about")
    func restoreWithSync() async {
        service.expirationAfterSync = nextMonth

        await sut.restore(analytics: makeAnalytics())

        #expect(sut.isValidSubscription)
        #expect(sut.message == nil)
    }

    @Test("Should tell when there is nothing to restore, unless the person gave up", arguments: [true, false])
    func restoreNothing(isSyncAccepted: Bool) async {
        service.isSyncAccepted = isSyncAccepted

        await sut.restore(analytics: makeAnalytics())

        #expect(!sut.isValidSubscription)
        #expect(sut.message == (isSyncAccepted ? "Nenhuma assinatura ativa foi encontrada." : nil))
    }
}
