import Foundation
import TonAPI
import TonSwift

protocol TonBalanceService {
    func loadBalance(wallet: Wallet) async throws -> TonBalance
}

extension TonBalanceService {
    func loadBalance(wallet: Wallet, address: Address?) async throws -> TonBalance {
        try await loadBalance(wallet: wallet)
    }
}

final class TonBalanceServiceImplementation: TonBalanceService {
    private let apiProvider: APIProvider

    init(apiProvider: APIProvider) {
        self.apiProvider = apiProvider
    }

    func loadBalance(wallet: Wallet) async throws -> TonBalance {
        try await loadBalance(wallet: wallet, address: nil)
    }

    func loadBalance(wallet: Wallet, address: Address?) async throws -> TonBalance {
        let account = try await apiProvider.api(wallet.network).getAccountInfo(
            accountId: (address ?? wallet.address).toRaw()
        )
        return TonBalance(amount: account.balance)
    }
}
