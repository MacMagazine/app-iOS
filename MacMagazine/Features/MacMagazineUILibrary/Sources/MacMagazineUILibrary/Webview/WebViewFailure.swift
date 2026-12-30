import Foundation
@preconcurrency import WebKit

/// User-facing classification of a failed web load.
enum WebViewFailure: Equatable {
    case connection
    case unknown
    case walletPass

    init(_ error: Error) {
        var underlying = error
        if case let WebPage.NavigationError.failedProvisionalNavigation(inner) = error {
            underlying = inner
        }

        let nsError = underlying as NSError
        let isConnectivity = nsError.domain == NSURLErrorDomain
            && Self.connectivityCodes.contains(URLError.Code(rawValue: nsError.code))
        self = isConnectivity ? .connection : .unknown
    }

    var title: String {
        switch self {
        case .connection: "Sem conexão"
        case .unknown: "Não foi possível carregar"
        case .walletPass: "Estamos com um problema"
        }
    }

    var message: String {
        switch self {
        case .connection: "Verifique sua conexão com a internet e tente novamente."
        case .unknown: "Algo deu errado ao carregar o conteúdo. Tente novamente em instantes."
        case .walletPass: "Não foi possível adicionar este tíquete à Carteira."
        }
    }

    var systemImage: String {
        switch self {
        case .connection, .walletPass: "wifi.exclamationmark"
        case .unknown: "exclamationmark.triangle"
        }
    }

    private static let connectivityCodes: Set<URLError.Code> = [
        .notConnectedToInternet,
        .networkConnectionLost,
        .dataNotAllowed,
        .internationalRoamingOff,
        .timedOut,
        .cannotFindHost,
        .cannotConnectToHost,
        .dnsLookupFailed
    ]
}
