import Foundation

struct ProblemReport: Equatable {
    static let minimumDescriptionLength = 10

    enum Screen: String, CaseIterable, Identifiable {
        case news
        case post
        case podcasts
        case videos
        case search
        case live
        case settings
        case notifications
        case widgetOrWatch
        case other

        var id: String { rawValue }

        var title: String {
            switch self {
            case .news: "Lista de notícias"
            case .post: "Leitura de um post"
            case .podcasts: "Podcasts"
            case .videos: "Vídeos"
            case .search: "Busca"
            case .live: "MM Live"
            case .settings: "Ajustes"
            case .notifications: "Notificações"
            case .widgetOrWatch: "Widget ou Apple Watch"
            case .other: "Outra / não sei"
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
    var screen = Screen.other
    var frequency = Frequency.sometimes

    var trimmedDescription: String {
        whatHappened.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var canSubmit: Bool {
        trimmedDescription.count >= Self.minimumDescriptionLength
    }

    var body: String {
        """
        Olá MM, gostaria de reportar um problema no app.

        - O que aconteceu:
        \(trimmedDescription)

        - Onde aconteceu:
        \(screen.title)

        - Com que frequência:
        \(frequency.title)

        As informações técnicas do app seguem no anexo \(ProblemDiagnostics.fileName).
        """
    }

    static func subject(version: String?) -> String {
        "Relato de problema no app MacMagazine \(version ?? "versão desconhecida")"
    }
}
