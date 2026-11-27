import Foundation

enum AppError: LocalizedError, Equatable {
    case notConfigured
    case googleSignInUnavailable
    case invalidURL
    case invalidResponse
    case httpStatus(Int)
    case decoding
    case noData
    case network(String)
    case unauthorized
    case validation(String)
    case notFound

    var errorDescription: String? {
        switch self {
        case .notConfigured: return L10n["error.firebase.notConfigured"]
        case .googleSignInUnavailable: return L10n["error.google.unavailable"]
        case .invalidURL: return L10n["error.url"]
        case .invalidResponse: return L10n["error.response"]
        case .httpStatus(let code): return String(format: L10n["error.http"], code)
        case .decoding: return L10n["error.decoding"]
        case .noData: return L10n["error.noData"]
        case .network(let message): return String(format: L10n["error.network"], message)
        case .unauthorized: return L10n["error.unauthorized"]
        case .validation(let message): return message
        case .notFound: return L10n["error.notFound"]
        }
    }

    static func from(_ error: Error) -> AppError {
        if let appError = error as? AppError { return appError }
        let nsError = error as NSError
        if nsError.domain == NSURLErrorDomain {
            return .network(nsError.localizedDescription)
        }
        return .network(nsError.localizedDescription)
    }
}
