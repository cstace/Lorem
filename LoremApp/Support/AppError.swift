import Foundation

/// Recoverable failures that the app may need to explain to someone.
enum AppError: LocalizedError, Equatable {
    case emptyStyleLibrary(styleName: String)
    case unsupportedAmount(GenerationAmount)
    case bundledStyleUnreadable(resourceName: String)

    var errorDescription: String? {
        switch self {
        case .emptyStyleLibrary(let styleName):
            "The style “\(styleName)” contains no sentences."
        case .unsupportedAmount(let amount):
            "“\(amount.displayName)” is not a supported amount."
        case .bundledStyleUnreadable(let resourceName):
            "The built-in style “\(resourceName)” could not be read."
        }
    }

    var recoverySuggestion: String? {
        switch self {
        case .emptyStyleLibrary:
            "Add at least one sentence to the style in the Lorem window."
        case .unsupportedAmount:
            "Choose an amount from the menu."
        case .bundledStyleUnreadable:
            "Reinstalling Lorem restores its built-in styles."
        }
    }
}
