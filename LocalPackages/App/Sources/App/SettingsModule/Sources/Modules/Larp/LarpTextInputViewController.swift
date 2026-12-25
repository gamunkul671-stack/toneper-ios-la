import TKUIKit
import UIKit

final class LarpTextInputViewController: GenericViewViewController<LarpTextInputView> {
    enum Mode {
        case walletCopy
        case displayedWallet
    }

    var onSubmit: ((String) -> Void)?

    private let mode: Mode
    private let initialText: String

    init(mode: Mode, initialText: String = "") {
        self.mode = mode
        self.initialText = initialText
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        switch mode {
        case .walletCopy:
            title = "Wallet copy"
            customView.hintLabel.text = "Paste TON address or .ton domain to mirror balances (demo)."
            customView.textField.placeholder = "EQ… or name.ton"
        case .displayedWallet:
            title = "Displayed wallet address"
            customView.hintLabel.text = "Optional cosmetic address shown in UI. Leave empty to reset."
            customView.textField.placeholder = "EQ… or name.ton"
        }
        customView.textField.text = initialText
        customView.applyButton.addTarget(self, action: #selector(applyTapped), for: .touchUpInside)
    }

    @objc
    private func applyTapped() {
        onSubmit?(customView.textField.text ?? "")
    }
}

final class LarpTextInputView: UIView {
    let hintLabel = UILabel()
    let textField = UITextField()
    let applyButton = TKButton()

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .Background.page

        hintLabel.numberOfLines = 0
        hintLabel.font = .systemFont(ofSize: 14, weight: .regular)
        hintLabel.textColor = .Text.secondary

        textField.borderStyle = .roundedRect
        textField.autocapitalizationType = .none
        textField.autocorrectionType = .no
        textField.font = .systemFont(ofSize: 16, weight: .medium)

        applyButton.configuration = TKButton.Configuration.actionButtonConfiguration(
            category: .primary,
            size: .large
        )
        applyButton.configuration.content = TKButton.Configuration.Content(title: .plainString("Save"))

        let stack = UIStackView(arrangedSubviews: [hintLabel, textField, applyButton])
        stack.axis = .vertical
        stack.spacing = 16
        addSubview(stack)
        stack.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: safeAreaLayoutGuide.topAnchor, constant: 24),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -16),
            textField.heightAnchor.constraint(equalToConstant: 48),
            applyButton.heightAnchor.constraint(equalToConstant: 48),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}
