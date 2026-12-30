import AnalyticsLibrary
import FeedLibrary
import MacMagazineLibrary
import SwiftUI
import WidgetKit

struct WidgetView: View {
    @EnvironmentObject private var analytics: AnalyticsManager
    @Environment(\.widgetFamily) var widgetFamily
    var entry: WidgetEntry
    var content: [WidgetData] { entry.posts }

    var body: some View {
        Group {
            if content.isEmpty {
                Text("Nenhum conteúdo disponível.")
                    .font(.headline)
            } else {
                switch widgetFamily {
                case .systemMedium, .systemLarge, .systemExtraLargePortrait:
                    content(quantity: Self.quantity(for: widgetFamily, hidesImages: entry.imagePosition == .hidden))
                case .systemSmall,
                        .accessoryRectangular,
                        .accessoryInline:
                    WidgetElementView(post: content[0], imagePosition: entry.imagePosition)
                        .trackScreen(AnalyticsConstants.Screen.widget(widgetFamily.description).name, analytics: analytics)

                case .systemExtraLarge,
                        .accessoryCircular:
                    Text("Tamanho incompatível.")

                @unknown default:
                    Text("Tamanho incompatível.")
                }
            }
        }
    }

    static func quantity(for family: WidgetFamily, hidesImages: Bool) -> Int {
        switch family {
        case .systemMedium: 2
        case .systemLarge: hidesImages ? 4 : 3
        case .systemExtraLargePortrait: hidesImages ? 6 : 5
        default: 1
        }
    }

    private func content(quantity: Int) -> some View {
        ForEach(0 ..< min(quantity, content.count),
                id: \.self) { index in
            WidgetElementView(post: content[index], imagePosition: entry.imagePosition)
        }.header(title: "Últimas notícias", spacing: widgetFamily.spacing)
        .widgetRectangularAccessibility(
            url: content.first?.url,
            accessibilityValue: content.prefix(quantity).map(\.title).joined(separator: "; ")
        )
        .trackScreen(AnalyticsConstants.Screen.widget(widgetFamily.description).name, analytics: analytics)
    }
}

extension WidgetFamily {
    var showsPostDate: Bool {
        switch self {
        case .systemSmall, .systemLarge, .systemExtraLargePortrait: true
        default: false
        }
    }

    var spacing: CGFloat {
        switch self {
        case .systemMedium: 8
        case .systemLarge, .systemExtraLargePortrait: 4
        default: 0
        }
    }
}
