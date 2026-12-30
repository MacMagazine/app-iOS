import AppIntents
import WidgetKit

enum WidgetImagePosition {
    case trailing
    case leading
    case hidden
}

struct MacMagazineWidgetIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "MacMagazine"
    static let description = IntentDescription("Escolha como aparecem as imagens dos posts nos widgets de lista.")

    static var parameterSummary: some ParameterSummary {
        When(widgetFamily: .equalTo, .systemSmall) {
            Summary {
                \.$showsImage
            }
        } otherwise: {
            When(\.$showsImage, .equalTo, true) {
                Summary {
                    \.$showsImage
                    \.$imageOnLeft
                }
            } otherwise: {
                Summary {
                    \.$showsImage
                }
            }
        }
    }

    @Parameter(title: "Mostrar imagem", default: true)
    var showsImage: Bool

    @Parameter(title: "Imagem à esquerda", default: false)
    var imageOnLeft: Bool

    var imagePosition: WidgetImagePosition {
        guard showsImage else { return .hidden }
        return imageOnLeft ? .leading : .trailing
    }
}
