import Foundation

struct TONWalletKitIntegrationError: LocalizedError {
    let message: String

    var errorDescription: String? { message }
}
