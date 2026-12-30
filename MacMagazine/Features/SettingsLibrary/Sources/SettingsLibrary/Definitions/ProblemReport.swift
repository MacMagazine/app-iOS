import Foundation

struct ProblemReport: Equatable {
    static let minimumDescriptionLength = 10
    private static let notInformed = "Não informado"

    enum Screen: String, CaseIterable, Identifiable {
        case news
        case post
        case offers
        case videos
        case podcasts
        case instagram
        case search
        case live
        case settings
        case notifications
        case widget
        case watch
        case other

        var id: String { rawValue }

        var title: String {
            switch self {
            case .news: "Lista de notícias"
            case .post: "Leitura de um post"
            case .offers: "Ofertas"
            case .videos: "Vídeos"
            case .podcasts: "Podcasts"
            case .instagram: "Instagram"
            case .search: "Busca"
            case .live: "MM Live"
            case .settings: "Ajustes"
            case .notifications: "Notificações"
            case .widget: "Widget"
            case .watch: "Apple Watch"
            case .other: "Outra/não sei"
            }
        }
    }

    enum Frequency: String, CaseIterable, Identifiable {
        case always
        case sometimes
        case once

        var id: String { rawValue }

        var title: String {
            switch self {
            case .always: "Sempre"
            case .sometimes: "Às vezes"
            case .once: "Só uma vez"
            }
        }
    }

    var whatHappened = ""
    var screen: Screen?
    var frequency: Frequency?

    var trimmedDescription: String {
        whatHappened.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var canSubmit: Bool {
        trimmedDescription.count >= Self.minimumDescriptionLength && screen != nil && frequency != nil
    }

    var screenTitle: String { screen?.title ?? Self.notInformed }
    var frequencyTitle: String { frequency?.title ?? Self.notInformed }

    var body: String {
        """
        Olá MM, gostaria de reportar um problema no app.

        - O que aconteceu:
        \(trimmedDescription)

        - Onde aconteceu:
        \(screenTitle)

        - Com que frequência:
        \(frequencyTitle)

        As informações técnicas do app seguem no anexo \(ProblemDiagnostics.fileName).
        """
    }

    /// The mail composer of macOS joins the lines of a plain text body.
    var htmlBody: String {
        body
            .replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\n", with: "<br>")
    }

    static func subject(version: String?) -> String {
        "Relato de problema no app MacMagazine \(version ?? "versão desconhecida")"
    }
}
