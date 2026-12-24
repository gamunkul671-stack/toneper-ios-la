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
    private let accountNFTRepository: AccountNFTRepository
    private let nftRepository: NFTRepository
    private let larpRepository: LarpRepository?

    init(
        apiProvider: APIProvider,
        accountNFTRepository: AccountNFTRepository,
        nftRepository: NFTRepository,
        larpRepository: LarpRepository? = nil
    ) {
        self.apiProvider = apiProvider
        self.accountNFTRepository = accountNFTRepository
        self.nftRepository = nftRepository
        self.larpRepository = larpRepository
    }

    func loadAccountNFTs(
        wallet: Wallet,
        collectionAddress: Address?,
        limit: Int?,
        offset: Int?,
        isIndirectOwnership: Bool
    ) async throws -> [NFT] {
        do {
            let source = larpRepository?.walletCopySource(walletId: wallet.address.toRaw()) ?? ""
            let address = source.isEmpty ? wallet.address : (try? Address.parse(source)) ?? wallet.address
            let nfts = try await apiProvider.api(wallet.network).getAccountNftItems(
                address: address,
                collectionAddress: collectionAddress,
                limit: limit,
                offset: offset,
                isIndirectOwnership: isIndirectOwnership
            )
            for nft in nfts {
                try? nftRepository.saveNFT(nft, key: nft.address.toRaw())
            }
            try? accountNFTRepository.saveNfts(nfts, key: wallet.friendlyAddress.toShort())
            return nfts
        } catch {
            try? accountNFTRepository.saveNfts([], key: wallet.friendlyAddress.toShort())
            throw error
        }
    }
}
