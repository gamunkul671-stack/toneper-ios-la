import KeeperCore
import TKUIKit
import UIKit

final class LarpAccessViewController: GenericViewViewController<LarpAccessView> {
    var didActivate: (() -> Void)?

    private let demoLarpService: DemoLarpService

    init(demoLarpService: DemoLarpService) {
        self.demoLarpService = demoLarpService
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        customView.activateButton.addTarget(self, action: #selector(activateTapped), for: .touchUpInside)
        if !LarpFeatureFlags.licenseRequired {
            title = "LARP"
            customView.keyField.isHidden = true
            customView.activateButton.isHidden = true
            customView.serverLabel.text = DemoChainConfiguration.isEnabled
                ? "Demo chain (no key): \(DemoChainConfiguration.baseURL)"
                : "Demo server is not configured"
            return
        }
        title = "Activate LARP key"
        customView.keyField.text = demoLarpService.storedLicenseKey
        customView.serverLabel.text = DemoChainConfiguration.isEnabled
            ? "Server: \(DemoChainConfiguration.baseURL)"
            : "Demo server is not configured"
    }

    @objc
    private func activateTapped() {
        let key = customView.keyField.text ?? ""
        guard !key.isEmpty else { return }
        customView.activateButton.isEnabled = false
        Task { @MainActor in
            defer { customView.activateButton.isEnabled = true }
            let result = await demoLarpService.activateLicense(key: key)
            switch result {
            case .success:
                ToastPresenter.showToast(configuration: .defaultConfiguration(text: "Key activated"))
                didActivate?()
            case .alreadyUsed:
                ToastPresenter.showToast(configuration: .defaultConfiguration(text: "Key already used"))
            case let .invalid(hint):
                ToastPresenter.showToast(configuration: .defaultConfiguration(text: hint ?? "Invalid key"))
            case let .networkError(message):
                ToastPresenter.showToast(configuration: .defaultConfiguration(text: message ?? "Can't reach demo server"))
            }
        }
    }
}

final class LarpAccessView: UIView {
    let keyField = UITextField()
    let serverLabel = UILabel()
    let activateButton = TKButton()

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

        keyField.autocapitalizationType = .allCharacters
        keyField.autocorrectionType = .no
        keyField.placeholder = "LHOOD-XXX-XXX"
        keyField.borderStyle = .roundedRect
        keyField.font = .systemFont(ofSize: 16, weight: .medium)

        serverLabel.numberOfLines = 0
        serverLabel.textColor = .Text.secondary
        serverLabel.font = .systemFont(ofSize: 13, weight: .medium)

        activateButton.configuration = TKButton.Configuration.actionButtonConfiguration(
            category: .primary,
            size: .large
        )
        activateButton.configuration.content = TKButton.Configuration.Content(title: .plainString("Activate"))

        let stack = UIStackView(arrangedSubviews: [serverLabel, keyField, activateButton])
        stack.axis = .vertical
        stack.spacing = 16
        addSubview(stack)
        stack.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: safeAreaLayoutGuide.topAnchor, constant: 24),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -16),
            activateButton.heightAnchor.constraint(equalToConstant: 48),
            keyField.heightAnchor.constraint(equalToConstant: 48),
        ])
    }
}
