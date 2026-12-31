import Foundation

public enum HTTPError: Error, Equatable {
    case status(Int)
    case unreadableContent
}

extension HTTPError: LocalizedError {
    public var errorDescription: String? {
        switch self {
        case let .status(code): "O servidor não conseguiu responder (erro \(code)). Tente novamente mais tarde."
        case .unreadableContent: "Não foi possível ler a resposta do servidor. Tente novamente mais tarde."
        }
    }
}
