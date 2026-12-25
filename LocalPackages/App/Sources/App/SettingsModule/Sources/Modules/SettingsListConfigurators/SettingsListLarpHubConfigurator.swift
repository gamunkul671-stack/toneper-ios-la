import KeeperCore
import UIKit

final class SettingsListLarpHubConfigurator: SettingsListConfigurator {
    var didTapWalletCopy: (() -> Void)?
    var didTapDisplayedWallet: (() -> Void)?
    var didTapLarpCurrency: (() -> Void)?
    var didTapImportNft: (() -> Void)?
    var didTapManualNft: (() -> Void)?
    var didTapClearBalances: (() -> Void)?
    var didTapClearKey: (() -> Void)?
    var didUpdateState: ((SettingsListState) -> Void)?

    var title: String { "LARP" }

    init() {}

    func getInitialState() -> SettingsListState {
        var items: [SettingsListItemsSectionItem] = [
            .listItem(createWalletCopyItem()),
            .listItem(createCurrencyItem()),
            .listItem(createDisplayedWalletItem()),
            .listItem(createImportNftItem()),
            .listItem(createManualNftItem()),
            .listItem(createClearBalancesItem()),
        ]
        if LarpFeatureFlags.licenseRequired {
            items.append(.listItem(createClearKeyItem()))
        }
        return SettingsListState(sections: [
            .items(SettingsListItemsSection(items: items)),
        ])
    }

    private func createWalletCopyItem() -> SettingsListItem {
        SettingsListItem(
            id: .larpWalletCopyItemIdentifier,
            title: SettingsListItemTitle("Wallet copy"),
            accessory: .chevron,
            onTap: { [weak self] _ in self?.didTapWalletCopy?() }
        )
    }

    private func createDisplayedWalletItem() -> SettingsListItem {
        SettingsListItem(
            id: .larpDisplayedWalletItemIdentifier,
            title: SettingsListItemTitle("Displayed wallet address"),
            accessory: .chevron,
            onTap: { [weak self] _ in self?.didTapDisplayedWallet?() }
        )
    }

    private func createCurrencyItem() -> SettingsListItem {
        SettingsListItem(
            id: .larpCurrencyItemIdentifier,
            title: SettingsListItemTitle("LARP tokens"),
            accessory: .chevron,
            onTap: { [weak self] _ in self?.didTapLarpCurrency?() }
        )
    }

    private func createImportNftItem() -> SettingsListItem {
        SettingsListItem(
            id: .larpImportNftItemIdentifier,
            title: SettingsListItemTitle("Telegram Gifts & NFTs"),
            accessory: .chevron,
            onTap: { [weak self] _ in self?.didTapImportNft?() }
        )
    }

    private func createManualNftItem() -> SettingsListItem {
        SettingsListItem(
            id: .larpManualNftItemIdentifier,
            title: SettingsListItemTitle("Manual NFT"),
            accessory: .chevron,
            onTap: { [weak self] _ in self?.didTapManualNft?() }
        )
    }

    private func createClearBalancesItem() -> SettingsListItem {
        SettingsListItem(
            id: .larpClearBalancesItemIdentifier,
            title: SettingsListItemTitle("Clear demo balances"),
            onTap: { [weak self] _ in self?.didTapClearBalances?() }
        )
    }

    private func createClearKeyItem() -> SettingsListItem {
        SettingsListItem(
            id: .larpClearKeyItemIdentifier,
            title: SettingsListItemTitle("Clear key / enter new"),
            onTap: { [weak self] _ in self?.didTapClearKey?() }
        )
    }
}

private extension String {
    static let larpWalletCopyItemIdentifier = "LarpWalletCopyItem"
    static let larpDisplayedWalletItemIdentifier = "LarpDisplayedWalletItem"
    static let larpCurrencyItemIdentifier = "LarpCurrencyItem"
    static let larpImportNftItemIdentifier = "LarpImportNftItem"
    static let larpManualNftItemIdentifier = "LarpManualNftItem"
    static let larpClearBalancesItemIdentifier = "LarpClearBalancesItem"
    static let larpClearKeyItemIdentifier = "LarpClearKeyItem"
}
