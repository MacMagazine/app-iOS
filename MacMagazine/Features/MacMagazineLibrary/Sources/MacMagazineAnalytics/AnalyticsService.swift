import FirebaseAnalytics
import FirebaseCore
import Foundation
import StoreKit

/// Where the events go. Tests pass a closure of their own.
public struct AnalyticsService: Sendable {
    let send: @MainActor @Sendable (String, [String: any Sendable]) -> Void

    public init(send: @escaping @MainActor @Sendable (String, [String: any Sendable]) -> Void) {
        self.send = send
    }
}

public extension AnalyticsService {
    @MainActor private static var isConfigured = false

    static let firebase = AnalyticsService { name, parameters in
        guard isConfigured else { return }
        Analytics.logEvent(name, parameters: parameters)
    }

    /// Firebase takes the price and the currency from the App Store. Call it before the transaction is finished.
    @MainActor
    static func report(_ transaction: Transaction) {
        guard isConfigured else { return }
        Analytics.logTransaction(transaction)
    }

    /// Without a valid configuration file, as in a fresh checkout, nothing is sent.
    @MainActor
    static func configureFirebaseIfAvailable() {
        guard !isConfigured,
              let path = Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist"),
              let apiKey = NSDictionary(contentsOfFile: path)?["API_KEY"] as? String,
              !apiKey.contains("YOUR_API_KEY_HERE") else {
            return
        }

        FirebaseApp.configure()
        isConfigured = true
    }
}
