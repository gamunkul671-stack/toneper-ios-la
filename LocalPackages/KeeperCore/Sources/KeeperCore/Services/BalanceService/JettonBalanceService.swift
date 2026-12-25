import BigInt
import Foundation
import TonAPI
import TonSwift

protocol JettonBalanceService {
    func loadJettonsBalance(wallet: Wallet, currency: Currency) async throws -> [JettonBalance]
}

extension JettonBalanceService {
    func loadJettonsBalance(wallet: Wallet, currency: Currency, address: Address?) async throws -> [JettonBalance] {
        try await loadJettonsBalance(wallet: wallet, currency: currency)
    }
}

final class JettonBalanceServiceImplementation: JettonBalanceService {
    private let apiProvider: APIProvider

    init(apiProvider: APIProvider) {
        self.apiProvider = apiProvider
    }

    func loadJettonsBalance(wallet: Wallet, currency: Currency) async throws -> [JettonBalance] {
        try await loadJettonsBalance(wallet: wallet, currency: currency, address: nil)
    }

    func loadJettonsBalance(wallet: Wallet, currency: Currency, address: Address?) async throws -> [JettonBalance] {
        let currencies = Array(Set([Currency.USD, Currency.GRAM, currency]))
        let tokensBalance = try await apiProvider.api(wallet.network).getAccountJettonsBalances(
            address: address ?? wallet.address,
            currencies: currencies
        )
        return tokensBalance.filter { $0.item.jettonInfo.verification != .blacklist && !$0.quantity.isZero }
    }
}
