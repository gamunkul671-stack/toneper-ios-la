import KeeperCore
import Kingfisher
import TKUIKit
import UIKit

final class LarpGiftCatalogViewController: UIViewController {
    var didComplete: (() -> Void)?

    private let demoLarpService: DemoLarpService
    private let walletId: String

    private var gifts: [LarpGiftItem] = LarpGiftCatalog.load()
    private lazy var searchController: UISearchController = {
        let controller = UISearchController(searchResultsController: nil)
        controller.obscuresBackgroundDuringPresentation = false
        controller.searchResultsUpdater = self
        controller.searchBar.placeholder = "Search gifts & NFTs"
        return controller
    }()

    private lazy var collectionView: UICollectionView = {
        let itemSize = NSCollectionLayoutSize(widthDimension: .fractionalWidth(0.5), heightDimension: .estimated(220))
        let item = NSCollectionLayoutItem(layoutSize: itemSize)
        item.contentInsets = NSDirectionalEdgeInsets(top: 6, leading: 6, bottom: 6, trailing: 6)
        let groupSize = NSCollectionLayoutSize(widthDimension: .fractionalWidth(1), heightDimension: .estimated(220))
        let group = NSCollectionLayoutGroup.horizontal(layoutSize: groupSize, subitems: [item])
        let section = NSCollectionLayoutSection(group: group)
        section.contentInsets = NSDirectionalEdgeInsets(top: 8, leading: 10, bottom: 8, trailing: 10)
        let layout = UICollectionViewCompositionalLayout(section: section)
        let view = UICollectionView(frame: .zero, collectionViewLayout: layout)
        view.backgroundColor = .clear
        view.dataSource = self
        view.delegate = self
        view.register(GiftCell.self, forCellWithReuseIdentifier: GiftCell.reuseId)
        return view
    }()

    init(demoLarpService: DemoLarpService, walletId: String) {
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
        title = "Telegram Gifts & NFTs"
        view.backgroundColor = .Background.page
        navigationItem.searchController = searchController
        navigationItem.hidesSearchBarWhenScrolling = false
        definesPresentationContext = true

        view.addSubview(collectionView)
        collectionView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            collectionView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            collectionView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            collectionView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            collectionView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
    }
}

extension LarpGiftCatalogViewController: UISearchResultsUpdating {
    func updateSearchResults(for searchController: UISearchController) {
        gifts = LarpGiftCatalog.search(query: searchController.searchBar.text ?? "")
        collectionView.reloadData()
    }
}

extension LarpGiftCatalogViewController: UICollectionViewDataSource, UICollectionViewDelegate {
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        gifts.count
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: GiftCell.reuseId, for: indexPath) as! GiftCell
        cell.configure(gift: gifts[indexPath.item])
        return cell
    }

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        collectionView.deselectItem(at: indexPath, animated: true)
        let gift = gifts[indexPath.item]
        Task { @MainActor in
            ToastPresenter.showToast(configuration: .loading)
            let ok = await demoLarpService.addCatalogGiftNft(walletId: walletId, gift: gift)
            ToastPresenter.hideToast()
            if ok {
                ToastPresenter.showToast(configuration: .defaultConfiguration(text: "NFT added"))
                didComplete?()
            } else {
                ToastPresenter.showToast(configuration: .defaultConfiguration(text: "NFT mint failed"))
            }
        }
    }
}

private final class GiftCell: UICollectionViewCell {
    static let reuseId = "GiftCell"

    private let imageView = UIImageView()
    private let titleLabel = UILabel()
    private let subtitleLabel = UILabel()

    override init(frame: CGRect) {
        super.init(frame: frame)
        contentView.backgroundColor = .Background.content
        contentView.layer.cornerRadius = 12
        contentView.clipsToBounds = true

        imageView.contentMode = .scaleAspectFill
        imageView.clipsToBounds = true
        imageView.layer.cornerRadius = 10
        titleLabel.font = .systemFont(ofSize: 14, weight: .semibold)
        titleLabel.numberOfLines = 2
        subtitleLabel.font = .systemFont(ofSize: 12)
        subtitleLabel.textColor = .secondaryLabel
        subtitleLabel.numberOfLines = 1

        let stack = UIStackView(arrangedSubviews: [imageView, titleLabel, subtitleLabel])
        stack.axis = .vertical
        stack.spacing = 6
        stack.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 8),
            stack.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 8),
            stack.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -8),
            stack.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -8),
            imageView.heightAnchor.constraint(equalToConstant: 120),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(gift: LarpGiftItem) {
        titleLabel.text = gift.name
        subtitleLabel.text = gift.collection
        let urlString = gift.previewUrl.isEmpty ? gift.mediaUrl : gift.previewUrl
        if let url = URL(string: urlString) {
            imageView.kf.setImage(with: url)
        } else {
            imageView.image = nil
        }
    }
}
