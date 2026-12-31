import FirebaseAnalytics
import Foundation

/// What the app reports. The names and parameters are the ones the reports of Firebase are built on.
public enum AnalyticsEvent: Equatable, Sendable {
    case appOpen
    case sessionEnd(duration: TimeInterval)
    case screenView(String)
    case buttonTap(buttonId: String, screen: String)
    case searchPerformed(query: String, resultsCount: Int)
    case itemSelected(itemId: String, itemType: String, position: Int)
    case orderChanged(name: String, items: [String])
    case purchaseInitiated(productId: String, price: String?)
    case purchaseCancelled
    case purchasePending
    case purchaseCompleted(productId: String, revenue: String?)
    case error(code: String, message: String, screen: String)
}

extension AnalyticsEvent {
    var name: String {
        switch self {
        case .appOpen: AnalyticsEventAppOpen
        case .sessionEnd: "session_end"
        case .screenView: AnalyticsEventScreenView
        case .buttonTap: "button_tap"
        case .searchPerformed: AnalyticsEventSearch
        case .itemSelected: AnalyticsEventSelectContent
        case let .orderChanged(name, _): "generic_data_\(name)"
        case .purchaseInitiated: "inapp_begin"
        case .purchaseCancelled: "inapp_cancelled"
        case .purchasePending: "inapp_pending"
        case .purchaseCompleted: AnalyticsEventInAppPurchase
        case .error: "error_occurred"
        }
    }

    var parameters: [String: any Sendable] {
        switch self {
        case .appOpen, .purchaseCancelled, .purchasePending:
            [:]
        case let .sessionEnd(duration):
            ["duration_seconds": duration]
        case let .screenView(screen):
            [AnalyticsParameterScreenName: screen]
        case let .buttonTap(buttonId, screen):
            ["button_id": buttonId, AnalyticsParameterScreenName: screen]
        case let .searchPerformed(query, resultsCount):
            [AnalyticsParameterSearchTerm: query, "results_count": resultsCount]
        case let .itemSelected(itemId, itemType, position):
            [AnalyticsParameterItemID: itemId, AnalyticsParameterContentType: itemType, "position": position]
        case .orderChanged(_, let items):
            [name: items.joined(separator: ", ")]
        case let .purchaseInitiated(productId, price):
            Self.parameters([AnalyticsParameterItemID: productId], adding: price, as: AnalyticsParameterPrice)
        case let .purchaseCompleted(productId, revenue):
            Self.parameters([AnalyticsParameterTransactionID: productId], adding: revenue, as: AnalyticsParameterValue)
        case let .error(code, message, screen):
            ["error_code": code, "error_message": message, AnalyticsParameterScreenName: screen]
        }
    }

    private static func parameters(
        _ parameters: [String: any Sendable],
        adding value: String?,
        as key: String
    ) -> [String: any Sendable] {
        guard let value else { return parameters }
        return parameters.merging([key: value]) { current, _ in current }
    }
}
