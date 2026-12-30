import AnalyticsLibrary
import SwiftUI
import WidgetKit

struct MacMagazineWidget: Widget {
    let kind: String = "MacMagazineRecentPostsWidget"
    let analytics = AnalyticsManager()

    private var supportedFamilies: [WidgetFamily] {
#if os(iOS)
        var families: [WidgetFamily] = [.accessoryRectangular,
                                        .accessoryInline,
                                        .systemSmall,
                                        .systemMedium,
                                        .systemLarge]
        if #available(iOS 27.0, *) {
            families.append(.systemExtraLargePortrait)
        }
        return families
#else
        return [.systemSmall,
                .systemMedium]
#endif
    }

    var body: some WidgetConfiguration {
        AppIntentConfiguration(
            kind: kind,
            intent: MacMagazineWidgetIntent.self,
            provider: MacMagazineTimelineProvider()
        ) { entry in
            WidgetView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
                .environmentObject(analytics)
        }
        .configurationDisplayName("MacMagazine")
        .description("Confira nossos últimos posts!")
        .supportedFamilies(supportedFamilies)
        .contentMarginsDisabled()
    }
}

#Preview("Small", as: .systemSmall) {
    MacMagazineWidget()
} timeline: {
    WidgetEntry(date: Date(),
                posts: [.placeholder, .placeholder, .placeholder])
}

#Preview("Medium", as: .systemMedium) {
    MacMagazineWidget()
} timeline: {
    WidgetEntry(date: Date(),
                     posts: [.placeholder, .placeholder, .placeholder])
}

#Preview("large", as: .systemLarge) {
    MacMagazineWidget()
} timeline: {
    WidgetEntry(date: Date(),
                posts: [.placeholder, .placeholder, .placeholder])
}

#Preview("Rectangular", as: .accessoryRectangular) {
    MacMagazineWidget()
} timeline: {
    WidgetEntry(date: Date(),
                     posts: [.placeholder])
}

#Preview("Inline", as: .accessoryInline) {
    MacMagazineWidget()
} timeline: {
    WidgetEntry(date: Date(),
                     posts: [.placeholder])
}
