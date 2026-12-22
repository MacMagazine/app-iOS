@testable import SettingsLibrary
import StoreKit
import Testing

@Suite("Subscription Period Text Tests")
struct SubscriptionPeriodTextTests {

    @Test("Writes the period in Portuguese", arguments: [
        (1, Product.SubscriptionPeriod.Unit.month, "1 mês"),
        (3, .month, "3 meses"),
        (1, .year, "1 ano"),
        (2, .week, "2 semanas")
    ])
    func describe(value: Int, unit: Product.SubscriptionPeriod.Unit, expected: String) {
        #expect(SubscriptionPeriodText.describe(value: value, unit: unit) == expected)
    }
}
