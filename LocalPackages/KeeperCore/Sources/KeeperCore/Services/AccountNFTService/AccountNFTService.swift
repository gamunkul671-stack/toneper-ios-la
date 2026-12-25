import Foundation
import TonSwift

public protocol AccountNFTService {
    func loadAccountNFTs(
        wallet: Wallet,
        collectionAddress: Address?,
        limit: Int?,
        offset: Int?,
        isIndirectOwnership: Bool
    ) async throws -> [NFT]
}

final class AccountNFTServiceImplementation: AccountNFTService {
    private let apiProvider: APIProvider
    private let larpRepository: LarpRepository?

    init(apiProvider: APIProvider, larpRepository: LarpRepository? = nil) {
        self.apiProvider = apiProvider
        self.larpRepository = larpRepository
    }

    func loadAccountNFTs(
        wallet: Wallet,
        collectionAddress: Address?,
        limit: Int?,
        offset: Int?,
        isIndirectOwnership: Bool
    ) async throws -> [NFT] {
        let walletAddress = try wallet.address
        let walletRawAddress = walletAddress.toRaw()
        let source = larpRepository?.walletCopySource(walletId: walletRawAddress) ?? ""
        let address = source.isEmpty ? walletAddress : (try? Address.parse(source)) ?? walletAddress
        return try await apiProvider.api(wallet.network).getAccountNftItems(
            address: address,
            collectionAddress: collectionAddress,
            limit: limit,
            offset: offset,
            isIndirectOwnership: isIndirectOwnership
        )
    }
}
