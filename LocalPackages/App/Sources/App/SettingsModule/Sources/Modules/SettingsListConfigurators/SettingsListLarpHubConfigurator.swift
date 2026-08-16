import KeeperCore
import TKUIKit
import UIKit

final class SettingsListLarpHubConfigurator: SettingsListConfigurator {
    var didTapLarpCurrency: (() -> Void)?
    var didTapClearBalances: (() -> Void)?
    var didTapClearKey: (() -> Void)?
    var didUpdateState: ((SettingsListState) -> Void)?

    var title: String { "LARP" }
    var isSelectable: Bool { false }

    init() {}

    func getInitialState() -> SettingsListState {
        SettingsListState(sections: [
            SettingsListSection.listItems(
                SettingsListItemsSection(items: [
                    .listItem(createCurrencyItem()),
                    .listItem(createClearBalancesItem()),
                    .listItem(createClearKeyItem()),
                ])
            ),
        ])
    }

    private func createCurrencyItem() -> SettingsListItem {
        SettingsListItem(
            id: .larpCurrencyItemIdentifier,
            cellConfiguration: TKListItemCell.Configuration(
                listItemContentViewConfiguration: TKListItemContentView.Configuration(
                    textContentViewConfiguration: TKListItemTextContentView.Configuration(
                        titleViewConfiguration: TKListItemTitleView.Configuration(title: "Larp Currency")
                    )
                )
            ),
            accessory: .chevron,
            onSelection: { [weak self] _ in self?.didTapLarpCurrency?() }
        )
    }

    private func createClearBalancesItem() -> SettingsListItem {
        SettingsListItem(
            id: .larpClearBalancesItemIdentifier,
            cellConfiguration: TKListItemCell.Configuration(
                listItemContentViewConfiguration: TKListItemContentView.Configuration(
                    textContentViewConfiguration: TKListItemTextContentView.Configuration(
                        titleViewConfiguration: TKListItemTitleView.Configuration(title: "Clear demo balances")
                    )
                )
            ),
            onSelection: { [weak self] _ in self?.didTapClearBalances?() }
        )
    }

    private func createClearKeyItem() -> SettingsListItem {
        SettingsListItem(
            id: .larpClearKeyItemIdentifier,
            cellConfiguration: TKListItemCell.Configuration(
                listItemContentViewConfiguration: TKListItemContentView.Configuration(
                    textContentViewConfiguration: TKListItemTextContentView.Configuration(
                        titleViewConfiguration: TKListItemTitleView.Configuration(title: "Clear key / enter new")
                    )
                )
            ),
            onSelection: { [weak self] _ in self?.didTapClearKey?() }
        )
    }
}

private extension String {
    static let larpCurrencyItemIdentifier = "LarpCurrencyItem"
    static let larpClearBalancesItemIdentifier = "LarpClearBalancesItem"
    static let larpClearKeyItemIdentifier = "LarpClearKeyItem"
}
