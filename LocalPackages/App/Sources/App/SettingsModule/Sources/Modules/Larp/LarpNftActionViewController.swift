import KeeperCore
import TKUIKit
import UIKit

final class LarpNftActionViewController: GenericViewViewController<LarpNftActionView> {
    enum Mode {
        case importLink
        case manual
    }

    var didComplete: (() -> Void)?

    private let mode: Mode
    private let demoLarpService: DemoLarpService
    private let walletId: String

    init(mode: Mode, demoLarpService: DemoLarpService, walletId: String) {
        self.mode = mode
        self.demoLarpService = demoLarpService
        self.walletId = walletId
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        switch mode {
        case .importLink:
            title = "Import NFT"
            customView.hintLabel.text = "Paste Getgems / Fragment link or NFT address (EQ… / 0:…)"
            customView.field1.placeholder = "NFT link or address"
            customView.field2.isHidden = true
            customView.field3.isHidden = true
            customView.field4.isHidden = true
            customView.actionButton.configuration.content = TKButton.Configuration.Content(title: .plainString("Import"))
        case .manual:
            title = "Manual NFT"
            customView.hintLabel.text = "Create a custom NFT on the demo chain"
            customView.field1.placeholder = "Name"
            customView.field2.placeholder = "Image URL"
            customView.field3.placeholder = "Lottie URL (optional)"
            customView.field4.placeholder = "Collection (optional)"
            customView.field2.isHidden = false
            customView.field3.isHidden = false
            customView.field4.isHidden = false
            customView.actionButton.configuration.content = TKButton.Configuration.Content(title: .plainString("Add NFT"))
        }

        customView.actionButton.addTarget(self, action: #selector(applyTapped), for: .touchUpInside)
    }

    @objc
    private func applyTapped() {
        customView.actionButton.isEnabled = false
        Task { @MainActor in
            defer { customView.actionButton.isEnabled = true }
            switch mode {
            case .importLink:
                let input = customView.field1.text ?? ""
                ToastPresenter.showToast(configuration: .loading)
                let result = await demoLarpService.importNftByLink(walletId: walletId, input: input)
                ToastPresenter.hideToast()
                switch result {
                case .success:
                    ToastPresenter.showToast(configuration: .defaultConfiguration(text: "NFT imported"))
                    didComplete?()
                case .notFound:
                    ToastPresenter.showToast(configuration: .defaultConfiguration(text: "NFT not found"))
                case let .failure(message):
                    ToastPresenter.showToast(configuration: .defaultConfiguration(text: message))
                }
            case .manual:
                let ok = await demoLarpService.addManualCustomNft(
                    walletId: walletId,
                    name: customView.field1.text ?? "",
                    imageUrl: customView.field2.text ?? "",
                    lottieUrl: customView.field3.text ?? "",
                    collection: customView.field4.text ?? ""
                )
                if ok {
                    ToastPresenter.showToast(configuration: .defaultConfiguration(text: "NFT added"))
                    didComplete?()
                } else {
                    ToastPresenter.showToast(configuration: .defaultConfiguration(text: "Enter name and image URL"))
                }
            }
        }
    }
}

final class LarpNftActionView: UIView {
    let hintLabel = UILabel()
    let field1 = UITextField()
    let field2 = UITextField()
    let field3 = UITextField()
    let field4 = UITextField()
    let actionButton = TKButton()

    override init(frame: CGRect) {
        super.init(frame: frame)
        setup()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setup() {
        backgroundColor = .Background.page

        hintLabel.numberOfLines = 0
        hintLabel.textColor = .Text.secondary
        hintLabel.font = .systemFont(ofSize: 13, weight: .medium)

        [field1, field2, field3, field4].forEach { field in
            field.autocapitalizationType = .none
            field.autocorrectionType = .no
            field.borderStyle = .roundedRect
            field.font = .systemFont(ofSize: 16, weight: .medium)
            field.heightAnchor.constraint(equalToConstant: 48).isActive = true
        }

        actionButton.configuration = TKButton.Configuration.actionButtonConfiguration(
            category: .primary,
            size: .large
        )
        actionButton.heightAnchor.constraint(equalToConstant: 48).isActive = true

        let stack = UIStackView(arrangedSubviews: [hintLabel, field1, field2, field3, field4, actionButton])
        stack.axis = .vertical
        stack.spacing = 12
        addSubview(stack)
        stack.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: safeAreaLayoutGuide.topAnchor, constant: 24),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -16),
        ])
    }
}
