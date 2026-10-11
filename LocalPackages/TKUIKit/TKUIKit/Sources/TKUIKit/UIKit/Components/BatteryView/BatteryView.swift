import SnapKit
import UIKit

public final class BatteryView: UIView {
    public enum Size {
        case size24
        case size34
        case size44
        case size52
        case size128
    }

    public enum State: Hashable {
        case fill(CGFloat)
        case emptyTinted
        case empty
    }

    public var state: State = .empty {
        didSet {
            guard state != oldValue else { return }
            updateAppearance(animated: true)
        }
    }

    private let size: Size
    private let bodyImageView = UIImageView()
    private let flashImageView = UIImageView()
    private let fillView = UIView()

    public init(size: Size) {
        self.size = size
        super.init(frame: .zero)
        setup()
        updateAppearance(animated: false)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setup() {
        flashImageView.contentMode = .scaleAspectFit
        bodyImageView.contentMode = .scaleAspectFit

        addSubview(bodyImageView)
        addSubview(flashImageView)
        addSubview(fillView)

        bodyImageView.snp.makeConstraints { make in
            make.edges.equalTo(self)
            make.width.equalTo(size.bodySize.width)
            make.height.equalTo(size.bodySize.height)
        }

        fillView.snp.makeConstraints { make in
            make.leading.equalTo(bodyImageView).offset(size.fillInsets.leading)
            make.trailing.equalTo(bodyImageView).offset(-size.fillInsets.trailing)
            make.bottom.equalTo(bodyImageView).offset(-size.fillInsets.bottom)
            make.height.equalTo(0)
        }

        if let flashSize = size.flashSize, flashSize != .zero {
            flashImageView.snp.makeConstraints { make in
                make.centerX.equalTo(bodyImageView)
                make.centerY.equalTo(bodyImageView).offset(size.bodySize.height * 0.05)
                make.width.equalTo(flashSize.width)
                make.height.equalTo(flashSize.height)
            }
        } else {
            flashImageView.isHidden = true
        }
    }

    private func updateAppearance(animated: Bool) {
        bodyImageView.image = size.bodyImage

        if let flashImage = size.flashImage {
            flashImageView.image = flashImage.withRenderingMode(.alwaysTemplate)
            flashImageView.tintColor = state.flashColor
            flashImageView.alpha = state.flashOpacity
            flashImageView.isHidden = false
        } else {
            flashImageView.isHidden = true
        }

        fillView.backgroundColor = state.fillColor
        fillView.alpha = state.fillOpacity
        fillView.layer.cornerRadius = size.fillCornerRadius
        fillView.layer.cornerCurve = .continuous
        fillView.layer.masksToBounds = true

        let fillHeight = calculatedFillHeight()
        fillView.snp.updateConstraints { make in
            make.height.equalTo(fillHeight)
        }

        if animated {
            UIView.animate(withDuration: 0.2, delay: 0, options: .curveEaseOut) {
                self.layoutIfNeeded()
                self.flashImageView.alpha = self.state.flashOpacity
            }
        } else {
            layoutIfNeeded()
        }
    }

    private func calculatedFillHeight() -> CGFloat {
        switch state {
        case let .fill(fill):
            size.fillMaximumHeight * min(1, max(fill, 0.2))
        case .emptyTinted, .empty:
            0
        }
    }
}

private extension BatteryView.Size {
    var bodyImage: UIImage {
        switch self {
        case .size24:
            .TKUIKit.Images.Battery.batteryBody24
        case .size34:
            .TKUIKit.Images.Battery.batteryBody34
        case .size44:
            .TKUIKit.Images.Battery.batteryBody44
        case .size52:
            .TKUIKit.Images.Battery.batteryBody52
        case .size128:
            .TKUIKit.Images.Battery.batteryBody128
        }
    }

    var bodySize: CGSize {
        switch self {
        case .size24:
            CGSize(width: 14, height: 24)
        case .size34:
            CGSize(width: 20, height: 34)
        case .size44:
            CGSize(width: 26, height: 44)
        case .size52:
            CGSize(width: 34, height: 52)
        case .size128:
            CGSize(width: 68, height: 114)
        }
    }

    var flashImage: UIImage? {
        switch self {
        case .size24, .size52:
            return nil
        case .size34, .size44, .size128:
            return .TKUIKit.Icons.Size16.batteryFlash
        }
    }

    var flashSize: CGSize? {
        switch self {
        case .size24, .size52:
            nil
        case .size34, .size44:
            CGSize(width: 9, height: 13)
        case .size128:
            CGSize(width: 28, height: 40)
        }
    }

    var fillCornerRadius: CGFloat {
        switch self {
        case .size24:
            1.5
        case .size34:
            2
        case .size44:
            3.5
        case .size52:
            5
        case .size128:
            8
        }
    }

    var fillMaximumHeight: CGFloat {
        switch self {
        case .size24:
            18
        case .size34:
            25
        case .size44:
            34
        case .size52:
            38
        case .size128:
            88
        }
    }

    var fillInsets: (leading: CGFloat, trailing: CGFloat, bottom: CGFloat) {
        switch self {
        case .size24:
            (2, 2, 2)
        case .size34:
            (3, 3, 3)
        case .size44:
            (3, 3, 3)
        case .size52:
            (4, 4, 5)
        case .size128:
            (8, 8, 8)
        }
    }
}

private extension BatteryView.State {
    var flashOpacity: CGFloat {
        switch self {
        case .fill:
            0
        case .emptyTinted, .empty:
            1
        }
    }

    var flashColor: UIColor {
        switch self {
        case .fill:
            .clear
        case .emptyTinted:
            .Accent.blue
        case .empty:
            .Icon.secondary
        }
    }

    var fillOpacity: CGFloat {
        switch self {
        case .fill:
            1
        case .emptyTinted, .empty:
            0
        }
    }

    var fillColor: UIColor {
        switch self {
        case let .fill(fill):
            fill <= 0.1 ? .Accent.orange : .Accent.blue
        case .emptyTinted, .empty:
            .Accent.orange
        }
    }
}
