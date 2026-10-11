import Foundation
import TronSwift

public struct TronWalletConfigurator {
    public enum Error: Swift.Error {
        case cancelled
    }

    private let walletsStore: WalletsStore
    private let mnemonicAccess: MnemonicAccess

    init(
        walletsStore: WalletsStore,
        mnemonicAccess: MnemonicAccess,
        configurationAssembly: ConfigurationAssembly
    ) {
        self.walletsStore = walletsStore
        self.mnemonicAccess = mnemonicAccess
    }

    public func turnOn(wallet: Wallet, passcodeProvider: () async -> String?) async throws {
        if wallet.tron != nil {
            return
        }
        guard let passcode = await passcodeProvider() else {
            throw Error.cancelled
        }
        let mnemonic = try await mnemonicAccess.getMnemonic(wallet: wallet, passcode: passcode)
        let tronKeyPair = try TonTron.derivedKeyPair(
            tonMnemonic: mnemonic.mnemonicWords,
            index: 0
        )
        let tron = try WalletTron(
            publicKey: tronKeyPair.publicKey,
            address: TronSwift.Address(publicKey: tronKeyPair.publicKey)
        )
        await walletsStore.setWalletTron(wallet: wallet, tron: tron)
    }

    public func turnOff(wallet: Wallet) async {
        await walletsStore.setWalletTron(wallet: wallet, tron: nil)
    }
}
