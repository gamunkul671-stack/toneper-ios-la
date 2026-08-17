import Foundation
import KeeperCoreComponents
import KeeperCoreSensitive
import TonSwift
import TonTransport
import TronSwift

public final class WalletAddController {
    private let walletsStore: WalletsStore
    private let tonProofTokenService: TonProofTokenService
    private let mnemonicAccess: MnemonicAccess
    private let tronBalanceService: TronBalanceService
    private let configurationAssembly: ConfigurationAssembly

    init(
        walletsStore: WalletsStore,
        tonProofTokenService: TonProofTokenService,
        mnemonicAccess: MnemonicAccess,
        tronBalanceService: TronBalanceService,
        configurationAssembly: ConfigurationAssembly
    ) {
        self.walletsStore = walletsStore
        self.tonProofTokenService = tonProofTokenService
        self.mnemonicAccess = mnemonicAccess
        self.tronBalanceService = tronBalanceService
        self.configurationAssembly = configurationAssembly
    }

    public func createWallet(
        metaData: WalletMetaData,
        passcode: String,
        mnemonicWords: [String],
        setupSettings: WalletSetupSettings = WalletSetupSettings()
    ) async throws {
        let mnemonic = CoreMnemonic(mnemonicWords: mnemonicWords, type: .guessByWords(mnemonicWords))
        let keyPair = try mnemonic.toKeyPair()
        let walletIdentity = WalletIdentity(
            network: .mainnet,
            kind: .Regular(keyPair.publicKey, .currentVersion)
        )
        let wallet = Wallet(
            id: UUID().uuidString,
            identity: walletIdentity,
            metaData: metaData,
            setupSettings: setupSettings,
            batterySettings: BatterySettings()
        )

        await tonProofTokenService.loadTokensFor(
            pairs: [WalletPrivateKeyPair(
                wallet: wallet,
                privateKey: keyPair.privateKey
            )]
        )
        try mnemonicAccess.ensurePasscode(passcode)
        try await mnemonicAccess.saveMnemonic(mnemonic, wallet: wallet, passcode: passcode)

        await walletsStore.addWallets([wallet])
    }

    public enum AddWalletRevisionError: Swift.Error {
        case unsupportedWalletKind
    }

    public func addWalletRevision(wallet: Wallet, revision: WalletContractVersion, passcode: String) async throws {
        let mnemonic = try await mnemonicAccess.getMnemonic(wallet: wallet, passcode: passcode)
        let keyPair = try mnemonic.toKeyPair()

        let newWalletKind: WalletKind
        switch wallet.identity.kind {
        case let .Regular(publicKey, _):
            newWalletKind = .Regular(publicKey, revision)
        case let .Signer(publicKey, _):
            newWalletKind = .Signer(publicKey, revision)
        case let .SignerDevice(publicKey, _):
            newWalletKind = .SignerDevice(publicKey, revision)
        default:
            throw AddWalletRevisionError.unsupportedWalletKind
        }

        let newWalletIdentity = WalletIdentity(
            network: wallet.identity.network,
            kind: newWalletKind
        )

        let wallet = Wallet(
            id: UUID().uuidString,
            identity: newWalletIdentity,
            metaData: wallet.metaData,
            setupSettings: wallet.setupSettings,
            batterySettings: BatterySettings()
        )

        await tonProofTokenService.loadTokensFor(
            pairs: [WalletPrivateKeyPair(
                wallet: wallet,
                privateKey: keyPair.privateKey
            )]
        )
        try mnemonicAccess.ensurePasscode(passcode)
        try await mnemonicAccess.saveMnemonic(mnemonic, wallet: wallet, passcode: passcode)
        await walletsStore.addWallets([wallet])
    }

    public func importWallets(
        mnemonic: CoreMnemonic,
        revisions: [WalletContractVersion],
        metaData: WalletMetaData,
        passcode: String,
        network: Network
    ) async throws {
        let keyPair = try mnemonic.toKeyPair()
        let tron = await loadImportedWalletTronIfPositiveBalance(
            mnemonicWords: mnemonic.mnemonicWords,
            network: network
        )
        let addPostfix = revisions.count > 1

        let wallets = revisions.map { revision in
            let label = addPostfix ? "\(metaData.label) \(revision.rawValue)" : metaData.label
            let revisionMetaData = WalletMetaData(
                label: label,
                tintColor: metaData.tintColor,
                icon: metaData.icon
            )

            let walletIdentity = WalletIdentity(
                network: network,
                kind: .Regular(keyPair.publicKey, revision)
            )

            return Wallet(
                id: UUID().uuidString,
                identity: walletIdentity,
                metaData: revisionMetaData,
                setupSettings: WalletSetupSettings(backupDate: Date()),
                batterySettings: BatterySettings(),
                tron: tron
            )
        }

        await tonProofTokenService.loadTokensFor(
            pairs: wallets.map {
                WalletPrivateKeyPair(
                    wallet: $0,
                    privateKey: keyPair.privateKey
                )
            }
        )
        try mnemonicAccess.ensurePasscode(passcode)
        try await mnemonicAccess.saveMnemonic(
            mnemonic,
            wallets: wallets,
            passcode: passcode
        )
        await walletsStore.addWallets(wallets)
    }

    private func loadImportedWalletTronIfPositiveBalance(
        mnemonicWords: [String],
        network: Network
    ) async -> WalletTron? {
        guard network == .mainnet else {
            return nil
        }

        guard let tronKeyPair = try? TonTron.derivedKeyPair(
            tonMnemonic: mnemonicWords,
            index: 0,
            useBip39DerivationForBip39Mnemonics: configurationAssembly
                .configuration
                .featureEnabled(.tronBip39ImportFix)
        ),
            let tronAddress = try? TronSwift.Address(publicKey: tronKeyPair.publicKey)
        else {
            return nil
        }

        guard let tronBalance = try? await tronBalanceService.loadBalance(
            address: tronAddress,
            includingTransferFees: true
        ), !tronBalance.amount.isZero else {
            return nil
        }

        return WalletTron(
            publicKey: tronKeyPair.publicKey,
            address: tronAddress,
            isOn: false
        )
    }

    public func importWatchOnlyWallet(
        resolvableAddress: ResolvableAddress,
        metaData: WalletMetaData
    ) async throws {
        let wallet = Wallet(
            id: UUID().uuidString,
            identity: WalletIdentity(network: .mainnet, kind: .Watchonly(resolvableAddress)),
            metaData: metaData,
            setupSettings: WalletSetupSettings(),
            batterySettings: BatterySettings()
        )
        await walletsStore.addWallets([wallet])
    }

    public func importKeystoneWallet(
        publicKey: TonSwift.PublicKey,
        revisions: [WalletContractVersion],
        xfp: String?,
        path: String?,
        metaData: WalletMetaData
    ) async throws {
        let addPostfix = revisions.count > 1

        let wallets = revisions.map { revision in
            let label = addPostfix ? "\(metaData.label) \(revision.rawValue)" : metaData.label
            let revisionMetaData = WalletMetaData(
                label: label,
                tintColor: metaData.tintColor,
                icon: metaData.icon
            )

            let identity = WalletIdentity(
                network: .mainnet,
                kind: .Keystone(publicKey, xfp, path, revision)
            )

            return Wallet(
                id: UUID().uuidString,
                identity: identity,
                metaData: revisionMetaData,
                setupSettings: WalletSetupSettings(backupDate: Date()),
                batterySettings: BatterySettings()
            )
        }
        await walletsStore.addWallets(wallets)
    }

    public func importSignerWallet(
        publicKey: TonSwift.PublicKey,
        revisions: [WalletContractVersion],
        metaData: WalletMetaData,
        isDevice: Bool
    ) async throws {
        let addPostfix = revisions.count > 1

        let wallets = revisions.map { revision in
            let label = addPostfix ? "\(metaData.label) \(revision.rawValue)" : metaData.label
            let revisionMetaData = WalletMetaData(
                label: label,
                tintColor: metaData.tintColor,
                icon: metaData.icon
            )

            let identity: WalletIdentity
            if isDevice {
                identity = WalletIdentity(
                    network: .mainnet,
                    kind: .SignerDevice(publicKey, revision)
                )
            } else {
                identity = WalletIdentity(
                    network: .mainnet,
                    kind: .Signer(publicKey, revision)
                )
            }

            return Wallet(
                id: UUID().uuidString,
                identity: identity,
                metaData: revisionMetaData,
                setupSettings: WalletSetupSettings(backupDate: Date()),
                batterySettings: BatterySettings()
            )
        }
        await walletsStore.addWallets(wallets)
    }

    public func importLedgerWallets(
        accounts: [LedgerAccount],
        deviceId: String,
        deviceProductName: String,
        metaData: WalletMetaData
    ) async throws {
        let addPostfix = accounts.count > 1

        let wallets = accounts.enumerated().map { index, account in
            let label = addPostfix ? "\(metaData.label) \(index + 1)" : metaData.label
            let accountMetaData = WalletMetaData(
                label: label,
                tintColor: metaData.tintColor,
                icon: metaData.icon
            )

            let device = Wallet.LedgerDevice(deviceId: deviceId, deviceModel: deviceProductName, accountIndex: Int16(account.path.index))

            let identity = WalletIdentity(
                network: .mainnet,
                kind: .Ledger(account.publicKey, .v4R2, device)
            )

            return Wallet(
                id: UUID().uuidString,
                identity: identity,
                metaData: accountMetaData,
                setupSettings: WalletSetupSettings(backupDate: Date()),
                batterySettings: BatterySettings()
            )
        }
        await walletsStore.addWallets(wallets)
    }
}
