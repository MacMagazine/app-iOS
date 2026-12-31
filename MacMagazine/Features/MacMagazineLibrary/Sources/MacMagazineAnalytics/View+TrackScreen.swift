import SwiftUI

public extension View {
    func trackScreen(_ screen: String, analytics: AnalyticsManager) -> some View {
        onAppear { analytics.track(.screenView(screen)) }
    }
}
