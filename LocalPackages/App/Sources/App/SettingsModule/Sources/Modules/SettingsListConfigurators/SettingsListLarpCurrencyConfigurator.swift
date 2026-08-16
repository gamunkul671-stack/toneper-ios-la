import KeeperCore
import TKUIKit
import UIKit

final class SettingsListLarpCurrencyConfigurator: SettingsListConfigurator {
    var didMintToken: ((_ option: DemoLarpTokenOption, _ amount: Decimal) -> Void)?
    var didUpdateState: ((SettingsListState) -> Void)?

    var title: String { "Demo token faucet" }
    var isSelectable: Bool { false }

    private let options: [DemoLarpTokenOption]

    init(options: [DemoLarpTokenOption]) {
        self.options = options
    }

    func getInitialState() -> SettingsListState {
        let items = options.map { option in
            SettingsListItemsSectionItem.listItem(
                SettingsListItem(
                    id: "larp-token-\(option.faucetToken)",
                    cellConfiguration: TKListItemCell.Configuration(
                        listItemContentViewConfiguration: TKListItemContentView.Configuration(
                            textContentViewConfiguration: TKListItemTextContentView.Configuration(
                                titleViewConfiguration: TKListItemTitleView.Configuration(title: option.title)
                            )
                        )
                    ),
                    accessory: .chevron,
                    onSelection: { [weak self] view in
                        self?.promptAmount(for: option, sourceView: view)
                    }
                )
            )
        }
        return SettingsListState(sections: [
            SettingsListSection.listItems(SettingsListItemsSection(items: items)),
        ])
    }

    private func promptAmount(for option: DemoLarpTokenOption, sourceView: UIView?) {
        let alert = UIAlertController(
            title: option.title,
            message: "Enter amount to mint",
            preferredStyle: .alert
        )
        alert.addTextField { field in
            field.keyboardType = .decimalPad
            field.placeholder = "0"
        }
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(
            UIAlertAction(title: "Mint", style: .default) { [weak self] _ in
                guard let self else { return }
                let raw = alert.textFields?.first?.text ?? ""
                let normalized = raw.replacingOccurrences(of: ",", with: ".")
                guard let amount = Decimal(string: normalized), amount > 0 else {
                    ToastPresenter.showToast(configuration: .defaultConfiguration(text: "Enter amount"))
                    return
                }
                didMintToken?(option, amount)
            }
        )

        let presenter = sourceView?.window?.rootViewController?.topPresentedViewController()
            ?? sourceView?.findViewController()
        presenter?.present(alert, animated: true)
    }
}

private extension UIView {
    func findViewController() -> UIViewController? {
        sequence(first: self as UIResponder, next: { $0.next }).first(where: { $0 is UIViewController }) as? UIViewController
    }
}

private extension UIViewController {
    func topPresentedViewController() -> UIViewController {
        var controller: UIViewController = self
        while let presented = controller.presentedViewController {
            controller = presented
        }
        return controller
    }
}
