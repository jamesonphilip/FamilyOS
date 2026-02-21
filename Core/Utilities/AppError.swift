import Foundation

enum AppError: LocalizedError, Equatable {
    case configuration(String)
    case network(String)
    case unauthorized
    case validation(String)
    case notFound(String)
    case notificationsDisabled
    case unknown(String)

    var errorDescription: String? {
        switch self {
        case .configuration(let message):
            return message
        case .network(let message):
            return message
        case .unauthorized:
            return "Your session has expired. Please sign in again."
        case .validation(let message):
            return message
        case .notFound(let message):
            return message
        case .notificationsDisabled:
            return "Notifications are disabled in system settings."
        case .unknown(let message):
            return message
        }
    }

    static func from(_ error: Error) -> AppError {
        if let appError = error as? AppError {
            return appError
        }
        return .unknown(error.localizedDescription)
    }
}
