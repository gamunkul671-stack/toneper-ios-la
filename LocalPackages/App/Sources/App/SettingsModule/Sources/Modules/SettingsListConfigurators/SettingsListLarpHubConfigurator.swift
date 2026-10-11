import KeeperCore
import UIKit

final class SettingsListLarpHubConfigurator: SettingsListConfigurator {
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
            .listItem(createCurrencyItem()),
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

    private func createCurrencyItem() -> SettingsListItem {
        SettingsListItem(
            id: .larpCurrencyItemIdentifier,
            title: SettingsListItemTitle("Larp Currency"),
            accessory: .chevron,
            onTap: { [weak self] _ in self?.didTapLarpCurrency?() }
        )
    }

    private func createImportNftItem() -> SettingsListItem {
        SettingsListItem(
            id: .larpImportNftItemIdentifier,
            title: SettingsListItemTitle("Import NFT"),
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
    static let larpCurrencyItemIdentifier = "LarpCurrencyItem"
    static let larpImportNftItemIdentifier = "LarpImportNftItem"
    static let larpManualNftItemIdentifier = "LarpManualNftItem"
    static let larpClearBalancesItemIdentifier = "LarpClearBalancesItem"
    static let larpClearKeyItemIdentifier = "LarpClearKeyItem"
}
