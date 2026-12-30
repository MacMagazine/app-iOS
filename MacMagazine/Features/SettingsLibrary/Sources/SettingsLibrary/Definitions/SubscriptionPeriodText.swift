import StoreKit

enum SubscriptionPeriodText {
    static func describe(value: Int, unit: Product.SubscriptionPeriod.Unit) -> String {
        let names: (one: String, many: String) = switch unit {
        case .day: ("dia", "dias")
        case .week: ("semana", "semanas")
        case .month: ("mês", "meses")
        case .year: ("ano", "anos")
        @unknown default: ("período", "períodos")
        }
        return "\(value) \(value == 1 ? names.one : names.many)"
    }
}
