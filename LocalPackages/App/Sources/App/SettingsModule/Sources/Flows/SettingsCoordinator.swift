import KeeperCore
import KeeperCoreComponents
import Stories
import TKAppInfo
import TKCoordinator
import TKCore
import TKLocalize
import TKLogging
import TKStories
import TKUIKit
import UIKit

final class SettingsCoordinator: RouterCoordinator<NavigationControllerRouter> {
    var didTapBattery: ((Wallet) -> Void)?
    var didTapSupport: (() -> Void)?

    private let wallet: Wallet
    private let inAppReviewService: InAppReviewService
    private let keeperCoreMainAssembly: KeeperCore.MainAssembly
    private let coreAssembly: TKCore.CoreAssembly

    init(
        wallet: Wallet,
        inAppReviewService: InAppReviewService,
        keeperCoreMainAssembly: KeeperCore.MainAssembly,
        coreAssembly: TKCore.CoreAssembly,
        router: NavigationControllerRouter
    ) {
        self.wallet = wallet
        self.inAppReviewService = inAppReviewService
        self.keeperCoreMainAssembly = keeperCoreMainAssembly
        self.coreAssembly = coreAssembly
        super.init(router: router)
    }

    override func start() {
        openSettingsRoot()
    }
}

private extension SettingsCoordinator {
    func presentAlertController(title: String, message: String?, actions: [UIAlertAction]) {
        let alertController = UIAlertController(title: title, message: message, preferredStyle: .alert)
        actions.forEach { action in alertController.addAction(action) }
        router.rootViewController.present(alertController, animated: true)
    }

    func openSettingsRoot() {
        let configurator = SettingsListRootConfigurator(
            wallet: wallet,
            walletsStore: keeperCoreMainAssembly.storesAssembly.walletsStore,
            currencyStore: keeperCoreMainAssembly.storesAssembly.currencyStore,
            appSettingsStore: keeperCoreMainAssembly.storesAssembly.appSettingsStore,
            mnemonicsAccess: keeperCoreMainAssembly.secureAssembly.mnemonicAccess,
            inAppReviewService: inAppReviewService,
            configuration: keeperCoreMainAssembly.configurationAssembly.configuration,
            walletDeleteController: keeperCoreMainAssembly.walletDeleteController,
            anaylticsProvider: coreAssembly.analyticsProvider,
            tronWalletConfigurator: keeperCoreMainAssembly.tronUSDTAssembly.walletConfigurator(),
            tronBalanceService: keeperCoreMainAssembly.tronUSDTAssembly.balanceService(),
            walletNotificationStore: keeperCoreMainAssembly.storesAssembly.walletNotificationStore,
            demoLarpService: keeperCoreMainAssembly.servicesAssembly.demoLarpService()
        )

        configurator.didRequirePasscode = { [weak self] in
            await self?.getPasscode()
        }

        configurator.didOpenURL = { [coreAssembly] in
            coreAssembly.urlOpener().open(url: $0)
        }

        configurator.didShowAlert = { [weak self] title, description, actions in
            self?.presentAlertController(title: title, message: description, actions: actions)
        }

        configurator.didTapEditWallet = { [weak self] wallet in
            self?.openEditWallet(wallet: wallet)
        }

        configurator.didTapCurrencySettings = { [weak self] in
            self?.openCurrencyPicker()
        }

        configurator.didTapSecuritySettings = { [weak self] in
            self?.openSecurity()
        }

        configurator.didTapLegal = { [weak self] in
            self?.openLegal()
        }

        configurator.didTapSupport = { [weak self] in
            self?.didTapSupport?()
        }

        configurator.didTapLanguage = { [weak self] in
            self?.openNativeSettings()
        }

        configurator.didTapBackup = { [weak self] wallet in
            self?.openBackup(wallet: wallet)
        }

        configurator.didTapSignOutRegularWallet = { [weak self] wallet in
            self?.deleteRegular(wallet: wallet, isSignOut: true)
        }

        configurator.didTapDeleteRegularWallet = { [weak self] wallet in
            self?.deleteRegular(wallet: wallet, isSignOut: false)
        }

        configurator.didTapNotifications = { [weak self] wallet in
            self?.openNotifications(wallet: wallet)
        }

        configurator.didTapW5Wallet = { [weak self] wallet in
            self?.openW5Story(wallet: wallet)
        }

        configurator.didTapV4Wallet = { [weak self] wallet in
            self?.addV4Wallet(wallet: wallet)
        }

        configurator.didTapBattery = { [weak self] wallet in
            self?.didTapBattery?(wallet)
        }

        configurator.didTapConnectedApps = { [weak self] wallet in
            self?.openConnectedApps(wallet: wallet)
        }

        configurator.didTapLarpHub = { [weak self] in
            self?.openLarpHub()
        }

        configurator.didDeleteWallet = { [weak self] in
            guard let self else { return }
            let wallets = self.keeperCoreMainAssembly.storesAssembly.walletsStore.wallets
            if !wallets.isEmpty {
                self.router.pop(animated: true)
            }
        }

        let module = SettingsListAssembly.module(configurator: configurator)

        module.output.didOpenDevMenu = { [weak self] in
            self?.openDevMenu()
        }

        module.viewController.setupBackButton()

        router.push(
            viewController: module.viewController,
            onPopClosures: { [weak self] in
                self?.didFinish?(self)
            }
        )
    }

    func openEditWallet(wallet: Wallet) {
        let addWalletModuleModule = AddWalletModule(
            dependencies: AddWalletModule.Dependencies(
                walletsUpdateAssembly: keeperCoreMainAssembly.walletUpdateAssembly,
                storesAssembly: keeperCoreMainAssembly.storesAssembly,
                coreAssembly: coreAssembly,
                scannerAssembly: keeperCoreMainAssembly.scannerAssembly(),
                configurationAssembly: keeperCoreMainAssembly.configurationAssembly
            )
        )

        let module = addWalletModuleModule.createCustomizeWalletModule(
            name: wallet.label,
            tintColor: wallet.tintColor,
            icon: wallet.metaData.icon,
            configurator: EditWalletCustomizeWalletViewModelConfigurator()
        )

        module.output.didCustomizeWallet = { [weak self] model in
            self?.updateWallet(wallet: wallet, model: model)
        }

        let navigationController = TKNavigationController(rootViewController: module.view)

        module.view.setupRightCloseButton { [weak navigationController] in
            navigationController?.dismiss(animated: true)
        }

        router.present(navigationController)
    }

    func didTapAddW5Wallet(wallet: Wallet) {
        let coordinator = AddWalletModule(
            dependencies: AddWalletModule.Dependencies(
                walletsUpdateAssembly: keeperCoreMainAssembly.walletUpdateAssembly,
                storesAssembly: keeperCoreMainAssembly.storesAssembly,
                coreAssembly: coreAssembly,
                scannerAssembly: keeperCoreMainAssembly.scannerAssembly(),
                configurationAssembly: keeperCoreMainAssembly.configurationAssembly
            )
        ).createAddDifferentRevisionWalletCoordinator(
            wallet: wallet,
            revisionToAdd: .v5R1,
            router: ViewControllerRouter(rootViewController: router.rootViewController)
        )

        coordinator.didAddedWallet = { [weak self] in
            self?.router.pop(animated: true)
        }

        addChild(coordinator)
        coordinator.start()
    }

    func openW5Story(wallet: Wallet) {
        let storiesViewController = TKStoriesFactory.storiesViewController(
            models: [
                StoriesPageModel(
                    title: TKLocales.W5Stories.Gasless.title,
                    description: TKLocales.W5Stories.Gasless.subtitle,
                    backgroundImage: .image(.TKUIKit.Images.storyGasless)
                ),
                StoriesPageModel(
                    title: TKLocales.W5Stories.Messages.title,
                    description: TKLocales.W5Stories.Messages.subtitle,
                    backgroundImage: .image(.TKUIKit.Images.storyMessages)
                ),
                StoriesPageModel(
                    title: TKLocales.W5Stories.Phrase.title,
                    description: TKLocales.W5Stories.Phrase.subtitle,
                    button: StoriesPageModel.Button(
                        title: TKLocales.W5Stories.Phrase.button,
                        action: { [weak self] in
                            self?.router.dismiss(animated: true, completion: {
                                self?.didTapAddW5Wallet(wallet: wallet)
                            })
                        }
                    ),
                    backgroundImage: .image(.TKUIKit.Images.storyPhrase)
                ),
            ]
        )
        router.present(storiesViewController)
    }

    func addV4Wallet(wallet: Wallet) {
        let coordinator = AddWalletModule(
            dependencies: AddWalletModule.Dependencies(
                walletsUpdateAssembly: keeperCoreMainAssembly.walletUpdateAssembly,
                storesAssembly: keeperCoreMainAssembly.storesAssembly,
                coreAssembly: coreAssembly,
                scannerAssembly: keeperCoreMainAssembly.scannerAssembly(),
                configurationAssembly: keeperCoreMainAssembly.configurationAssembly
            )
        ).createAddDifferentRevisionWalletCoordinator(
            wallet: wallet,
            revisionToAdd: .v4R2,
            router: ViewControllerRouter(
                rootViewController: router.rootViewController
            )
        )

        coordinator.didAddedWallet = { [weak self] in
            self?.router.pop(animated: true)
        }

        addChild(coordinator)
        coordinator.start()
    }

    func updateWallet(wallet: Wallet, model: CustomizeWalletModel) {
        let walletsStore = keeperCoreMainAssembly.storesAssembly.walletsStore
        Task {
            await walletsStore.updateWalletMetaData(
                wallet,
                metaData: WalletMetaData(customizeWalletModel: model)
            )
        }
    }

    func openCurrencyPicker() {
        let configuration = SettingsListCurrencyPickerConfigurator(
            currencyStore: keeperCoreMainAssembly.storesAssembly.currencyStore,
            configuration: keeperCoreMainAssembly.configurationAssembly.configuration
        )
        configuration.didSelect = { [weak self] in
            self?.router.pop()
        }
        let module = SettingsListAssembly.module(configurator: configuration)
        module.viewController.setupBackButton()

        router.push(viewController: module.viewController)
    }

    func openBackup(wallet: Wallet) {
        let configuration = SettingsListBackupConfigurator(
            wallet: wallet,
            walletsStore: keeperCoreMainAssembly.storesAssembly.walletsStore,
            processedBalanceStore: keeperCoreMainAssembly.storesAssembly.processedBalanceStore,
            dateFormatter: keeperCoreMainAssembly.formattersAssembly.dateFormatter,
            amountFormatter: keeperCoreMainAssembly.formattersAssembly.amountFormatter
        )

        configuration.didTapBackupManually = { [weak self] in
            self?.openManuallyBackup(wallet: wallet)
        }

        configuration.didTapShowRecoveryPhrase = { [weak self] in
            self?.openRecoveryPhrase(wallet: wallet)
        }

        let module = SettingsListAssembly.module(configurator: configuration)
        module.viewController.setupBackButton()

        router.push(viewController: module.viewController)
    }

    func openSecurity() {
        let configuration = SettingsListSecurityConfigurator(
            securityStore: keeperCoreMainAssembly.storesAssembly.securityStore,
            mnemonicsAccess: keeperCoreMainAssembly.secureAssembly.mnemonicAccess,
            biometryProvider: BiometryProvider()
        )

        configuration.didRequirePasscode = { [weak self] in
            await self?.getPasscode()
        }

        configuration.didTapChangePasscode = { [openChangePasscode] in
            openChangePasscode()
        }

        let module = SettingsListAssembly.module(configurator: configuration)
        module.viewController.setupBackButton()

        router.push(viewController: module.viewController)
    }

    func openRecoveryPhrase(wallet: Wallet) {
        let coordinator = SettingsRecoveryPhraseCoordinator(
            wallet: wallet,
            keeperCoreMainAssembly: keeperCoreMainAssembly,
            coreAssembly: coreAssembly,
            router: router
        )

        coordinator.didFinish = { [weak self] in
            self?.removeChild($0)
        }

        addChild(coordinator)
        coordinator.start()
    }

    func openManuallyBackup(wallet: Wallet) {
        let coordinator = BackupModule(
            dependencies: BackupModule.Dependencies(
                keeperCoreMainAssembly: keeperCoreMainAssembly,
                coreAssembly: coreAssembly
            )
        ).createBackupCoordinator(
            router: router,
            wallet: wallet
        )

        coordinator.didFinish = { [weak self] in
            self?.removeChild($0)
        }

        addChild(coordinator)
        coordinator.start()
    }

    func openChangePasscode() {
        let navigationController = TKNavigationController()
        navigationController.configureTransparentAppearance()

        let coordinator = PasscodeChangeCoordinator(
            router: NavigationControllerRouter(
                rootViewController: navigationController
            ),
            keeperCoreAssembly: keeperCoreMainAssembly
        )

        coordinator.didCancel = { [weak self, weak coordinator] in
            guard let coordinator else { return }
            self?.removeChild(coordinator)
            self?.router.dismiss(animated: true)
        }

        coordinator.didChangePasscode = { [weak self, weak coordinator] in
            guard let coordinator else { return }
            self?.removeChild(coordinator)
            self?.router.dismiss(animated: true)
        }

        addChild(coordinator)
        coordinator.start()

        router.present(
            coordinator.router.rootViewController,
            onDismiss: { [weak self, weak coordinator] in
                guard let coordinator else { return }
                self?.removeChild(coordinator)
            }
        )
    }

    func deleteRegular(wallet: Wallet, isSignOut: Bool) {
        let viewController = SettingsDeleteWarningViewController(
            popupTitle: isSignOut ? TKLocales.SignOutWarning.title : TKLocales.DeleteWalletWarning.title,
            popupCaption: isSignOut ? TKLocales.SignOutWarning.caption : TKLocales.DeleteWalletWarning.caption,
            buttonTitle: isSignOut ? TKLocales.Actions.signOut : TKLocales.DeleteWalletWarning.button,
            walletName: wallet.iconWithName(
                attributes: TKTextStyle.body1.getAttributes(color: .Text.primary),
                iconColor: .Icon.primary,
                iconSide: 20
            )
        )
        let bottomSheetViewController = TKBottomSheetViewController(contentViewController: viewController)

        viewController.didTapSignOut = { [weak bottomSheetViewController, weak self] in
            bottomSheetViewController?.dismiss(completion: {
                guard let self else { return }
                Task {
                    guard let passcode = await self.getPasscode() else { return }
                    await self.keeperCoreMainAssembly.storesAssembly.walletNotificationStore.setNotificationIsOn(false, wallet: wallet)
                    await self.keeperCoreMainAssembly.walletDeleteController.deleteWallet(wallet: wallet, passcode: passcode)
                    await MainActor.run {
                        let wallets = self.keeperCoreMainAssembly.storesAssembly.walletsStore.wallets
                        if !wallets.isEmpty {
                            self.router.pop(animated: true)
                        }
                    }
                }
            })
        }

        viewController.didTapBackup = { [weak bottomSheetViewController, weak self] in
            bottomSheetViewController?.dismiss(completion: {
                if wallet.isBackupAvailable {
                    if wallet.hasBackup {
                        self?.openRecoveryPhrase(wallet: wallet)
                    } else {
                        self?.openManuallyBackup(wallet: wallet)
                    }
                }
            })
        }

        bottomSheetViewController.present(fromViewController: router.rootViewController)
    }

    func openLarpHub() {
        let demoLarpService = keeperCoreMainAssembly.servicesAssembly.demoLarpService()
        if demoLarpService.isLicenseActivated {
            pushLarpHub(demoLarpService: demoLarpService)
        } else {
            openLarpAccess(demoLarpService: demoLarpService)
        }
    }

    func openLarpAccess(demoLarpService: DemoLarpService) {
        let viewController = LarpAccessViewController(demoLarpService: demoLarpService)
        viewController.setupBackButton()
        viewController.didActivate = { [weak self] in
            guard let self else { return }
            self.router.pop(animated: false)
            self.pushLarpHub(demoLarpService: demoLarpService)
        }
        router.push(viewController: viewController)
    }

    func pushLarpHub(demoLarpService: DemoLarpService) {
        let walletId = (try? demoLarpService.walletId(for: wallet)) ?? wallet.id
        let configuration = SettingsListLarpHubConfigurator()

        configuration.didTapLarpCurrency = { [weak self] in
            self?.openLarpCurrency(demoLarpService: demoLarpService, walletId: walletId)
        }

        configuration.didTapImportNft = { [weak self] in
            self?.openLarpNftAction(
                mode: .importLink,
                demoLarpService: demoLarpService,
                walletId: walletId
            )
        }

        configuration.didTapManualNft = { [weak self] in
            self?.openLarpNftAction(
                mode: .manual,
                demoLarpService: demoLarpService,
                walletId: walletId
            )
        }

        configuration.didTapClearBalances = { [weak self] in
            guard let self else { return }
            demoLarpService.clearDemoTokenBalances(walletId: walletId)
            self.keeperCoreMainAssembly.loadersAssembly.balanceLoader.loadWalletBalance(wallet: self.wallet)
            ToastPresenter.showToast(configuration: .defaultConfiguration(text: "Demo balances cleared"))
            self.router.pop(animated: true)
        }

        configuration.didTapClearKey = { [weak self] in
            demoLarpService.clearDemoLarpLicense()
            ToastPresenter.showToast(configuration: .defaultConfiguration(text: "LARP key cleared"))
            guard let self else { return }
            self.router.pop(animated: true)
            self.openLarpAccess(demoLarpService: demoLarpService)
        }

        let module = SettingsListAssembly.module(configurator: configuration)
        module.viewController.setupBackButton()
        router.push(viewController: module.viewController)
    }

    func openLarpCurrency(demoLarpService: DemoLarpService, walletId: String) {
        let configuration = SettingsListLarpCurrencyConfigurator(options: demoLarpService.mintTokenOptions)
        configuration.didMintToken = { [weak self] option, amount in
            Task { @MainActor in
                ToastPresenter.showToast(configuration: .loading)
                let result = await demoLarpService.faucetDemoToken(
                    walletId: walletId,
                    option: option,
                    amount: amount
                )
                ToastPresenter.hideToast()
                switch result {
                case .success:
                    ToastPresenter.showToast(
                        configuration: .defaultConfiguration(text: "\(option.title) minted: \(amount)")
                    )
                    guard let self else { return }
                    self.keeperCoreMainAssembly.loadersAssembly.balanceLoader.loadWalletBalance(wallet: self.wallet)
                    self.router.pop(animated: true)
                case let .failure(message):
                    ToastPresenter.showToast(configuration: .defaultConfiguration(text: message))
                }
            }
        }

        let module = SettingsListAssembly.module(configurator: configuration)
        module.viewController.setupBackButton()
        router.push(viewController: module.viewController)
    }

    func openLarpNftAction(mode: LarpNftActionViewController.Mode, demoLarpService: DemoLarpService, walletId: String) {
        let viewController = LarpNftActionViewController(
            mode: mode,
            demoLarpService: demoLarpService,
            walletId: walletId
        )
        viewController.setupBackButton()
        viewController.didComplete = { [weak self] in
            guard let self else { return }
            Task {
                let nftStore = self.keeperCoreMainAssembly.storesAssembly.walletNFTsStore(
                    wallet: self.wallet,
                    nftService: self.keeperCoreMainAssembly.servicesAssembly.accountNftService()
                )
                await nftStore.loadNFTs()
            }
            self.router.pop(animated: true)
        }
        router.push(viewController: viewController)
    }

    func openNativeSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        Log.d("open settings URL: \(url)")
        UIApplication.shared.open(url)
    }

    func openLegal() {
        let configuration = SettingsListLegalConfigurator()

        let module = SettingsListAssembly.module(configurator: configuration)
        module.viewController.setupBackButton()

        configuration.didTapFontLicense = { [weak self] in
            let viewController = FontLicenseViewController()
            viewController.setupBackButton()
            self?.router.push(viewController: viewController)
        }

        configuration.openUrl = { [coreAssembly] url in
            coreAssembly.urlOpener().open(url: url)
        }

        router.push(viewController: module.viewController)
    }

    func openNotifications(wallet: Wallet) {
        let configuration = SettingsListNotificationsConfigurator(
            wallet: wallet,
            walletNotificationStore: keeperCoreMainAssembly.storesAssembly.walletNotificationStore,
            notificationsService: keeperCoreMainAssembly.servicesAssembly.notificationsService(
                walletNotificationsStore: keeperCoreMainAssembly.storesAssembly.walletNotificationStore,
                tonConnectAppsStore: keeperCoreMainAssembly.tonConnectAssembly.tonConnectAppsStore
            ),
            tonConnectAppsStore: keeperCoreMainAssembly.tonConnectAssembly.tonConnectAppsStore,
            urlOpener: coreAssembly.urlOpener(),
            pushTokenProvider: PushNotificationTokenProvider()
        )

        let module = SettingsListAssembly.module(configurator: configuration)
        module.viewController.setupBackButton()

        router.push(viewController: module.viewController)
    }

    func getPasscode() async -> String? {
        let mnemonicAccess = keeperCoreMainAssembly.mnemonicAccess
        return await PasscodeInputCoordinator.getPasscode(
            parentCoordinator: self,
            parentRouter: router,
            mnemonicAccess: mnemonicAccess,
            securityStore: keeperCoreMainAssembly.storesAssembly.securityStore
        )
    }

    func getRNPasscode() async -> String? {
        return await PasscodeInputCoordinator.getPasscode(
            parentCoordinator: self,
            parentRouter: router,
            validator: PasscodeLegacyConfirmationValidator(
                mnemonicsRepository: keeperCoreMainAssembly.secureAssembly
                    .mnemonicAccess
                    .legacyRepository
                    .rn
            ),
            securityStore: keeperCoreMainAssembly.storesAssembly.securityStore
        )
    }

    func openConnectedApps(wallet: Wallet) {
        let tonConnectAppsStore = keeperCoreMainAssembly.tonConnectAssembly.tonConnectAppsStore
        let connectedAppsStore = keeperCoreMainAssembly.storesAssembly.connectedAppsStore(
            tonConnectAppsStore: tonConnectAppsStore
        )
        let configurator = SettingsListConnectedAppsConfigurator(connectedAppsStore: connectedAppsStore)
        configurator.didRequestShowAlert = { [weak self] title, actions in
            self?.presentAlertController(title: title, message: nil, actions: actions)
        }

        let module = SettingsListAssembly.module(configurator: configurator)
        router.push(viewController: module.viewController)
    }

    func openDevMenu() {
        let storiesAssembly = Stories.Assembly(
            keeperCoreAssembly: keeperCoreMainAssembly,
            coreAssembly: coreAssembly
        )
        let configuration = SettingsListDevMenuConfigurator(
            uniqueIdProvider: coreAssembly.uniqueIdProvider,
            storiesService: storiesAssembly.storiesService(),
            homeBannersStore: keeperCoreMainAssembly.storesAssembly.homeBannersStore,
            appInfoProvider: coreAssembly.appInfoProvider,
            featureFlags: coreAssembly.featureFlags,
            tkAppSettings: coreAssembly.tkAppSettings
        )
        configuration.didSelectExportLogs = { [weak self] in
            self?.exportLogs()
        }
        configuration.didSelectRNSeedPhrasesRecovery = {
            Task { @MainActor [weak self] in
                guard let self,
                      let passcode = await self.getRNPasscode() else { return }
                let mnemonicsAccess = keeperCoreMainAssembly.secureAssembly.mnemonicAccess
                let mnemonicsVault = mnemonicsAccess.legacyRepository.rn
                guard let mnemonics = try? await mnemonicsVault.getMnemonics(password: passcode) else {
                    return
                }
                self.openSeedPhrases(mnemonics: mnemonics)
            }
        }
        configuration.didSelectSeedPhrasesRecovery = {
            Task { @MainActor [weak self] in
                guard let self,
                      let passcode = await self.getPasscode() else { return }
                let mnemonicsAccess = keeperCoreMainAssembly.secureAssembly.mnemonicAccess
                let mnemonicsVault = mnemonicsAccess.legacyRepository.native
                do {
                    let mnemonics = try await mnemonicsVault.getMnemonics(password: passcode)
                    self.openSeedPhrases(mnemonics: mnemonics)
                } catch {
                    Log.e("🪵 failed to load legacy mnemonics in dev menu: \(error)")
                }
            }
        }
        configuration.didSelectStoreCountryCode = { [weak self] completion in
            self?.openStoreCountryCodeInput(completion: completion)
        }
        configuration.didSelectDeviceCountryCode = { [weak self] completion in
            self?.openDeviceCountryCodeInput(completion: completion)
        }
        configuration.didSelectFeatureFlags = { [weak self] in
            self?.openFeatureFlags()
        }
        configuration.didSelectTooltips = { [weak self] in
            self?.openTooltips()
        }
        configuration.didSelectDesignSystem = { [weak self] in
            self?.openDesignSystem()
        }

        let module = SettingsListAssembly.module(configurator: configuration)
        module.viewController.setupBackButton()

        router.push(viewController: module.viewController)
    }

    func openFeatureFlags() {
        let configuration = SettingsListFeatureFlagsConfigurator(
            featureFlags: coreAssembly.featureFlags,
            configurationAssembly: keeperCoreMainAssembly.configurationAssembly
        )
        let module = SettingsListAssembly.module(configurator: configuration)
        module.viewController.setupBackButton()
        router.push(viewController: module.viewController)
    }

    func openTooltips() {
        let configuration = SettingsListTooltipsConfigurator(
            commonTooltipSettings: coreAssembly.tooltipsAssembly.commonDataRepository,
            tooltipOverrides: coreAssembly.tooltipsAssembly.overrides,
            withdrawTooltipSettings: coreAssembly.tooltipsAssembly.withdrawButtonRepository,
            newHistoryEntryPointTooltipSettings: coreAssembly.tooltipsAssembly.newHistoryEntryPointRepository,
            tradeTabTooltipSettings: coreAssembly.tooltipsAssembly.tradeTabRepository
        )
        configuration.didSelectFirstLaunchDate = { [weak self] selectedDate, completion in
            self?.presentTooltipFirstLaunchDatePicker(selectedDate: selectedDate, completion: completion)
        }
        let module = SettingsListAssembly.module(configurator: configuration)
        module.viewController.setupBackButton()
        router.push(viewController: module.viewController)
    }

    func openDesignSystem() {
        let configuration = SettingsListDesignSystemConfigurator()
        configuration.didSelectCellsCatalog = { [weak self] in
            self?.openCellsCatalog()
        }
        configuration.didSelectTransactionCellPreviews = { [weak self] in
            self?.openTransactionCellPreviews()
        }
        configuration.didSelectIconButtonViewPreviews = { [weak self] in
            self?.openIconButtonViewPreviews()
        }
        configuration.didSelectWalletButtonPreviews = { [weak self] in
            self?.openWalletButtonPreviews()
        }
        configuration.didSelectBatterySwiftUIViewPreviews = { [weak self] in
            self?.openBatterySwiftUIViewPreviews()
        }
        configuration.didSelectNotificationBannerPreviews = { [weak self] in
            self?.openNotificationBannerPreviews()
        }
        configuration.didSelectButtonViewPreviews = { [weak self] in
            self?.openButtonViewPreviews()
        }
        configuration.didSelectModalCardHeaderPreviews = { [weak self] in
            self?.openModalCardHeaderPreviews()
        }
        configuration.didSelectListTitleViewPreviews = { [weak self] in
            self?.openListTitleViewPreviews()
        }
        configuration.didSelectTabCategoriesViewPreviews = { [weak self] in
            self?.openTabCategoriesViewPreviews()
        }
        configuration.didSelectPlaceholderViewPreviews = { [weak self] in
            self?.openPlaceholderViewPreviews()
        }
        configuration.didSelectChartPreviews = { [weak self] in
            self?.openChartPreviews()
        }

        let module = SettingsListAssembly.module(configurator: configuration)
        module.viewController.setupBackButton()
        router.push(viewController: module.viewController)
    }

    func openCellsCatalog() {
        let viewController = SettingsCellsCatalogViewController()
        viewController.title = "Cells"
        viewController.setupBackButton()
        router.push(viewController: viewController)
    }

    func openTransactionCellPreviews() {
        let viewController = SettingsTransactionCellPreviewsViewController()
        viewController.title = "Transaction Cell"
        viewController.setupBackButton()
        router.push(viewController: viewController)
    }

    func openButtonViewPreviews() {
        let viewController = SettingsButtonViewPreviewsViewController()
        viewController.title = "Button View"
        viewController.setupBackButton()
        router.push(viewController: viewController)
    }

    func openIconButtonViewPreviews() {
        let viewController = SettingsIconButtonViewPreviewsViewController()
        viewController.title = "Icon Button View"
        viewController.setupBackButton()
        router.push(viewController: viewController)
    }

    func openWalletButtonPreviews() {
        let viewController = SettingsWalletButtonPreviewsViewController()
        viewController.title = "Wallet Button"
        viewController.setupBackButton()
        router.push(viewController: viewController)
    }

    func openBatterySwiftUIViewPreviews() {
        let viewController = SettingsBatterySwiftUIViewPreviewsViewController()
        viewController.title = "Battery SwiftUI View"
        viewController.setupBackButton()
        router.push(viewController: viewController)
    }

    func openNotificationBannerPreviews() {
        let viewController = SettingsNotificationBannerPreviewsViewController()
        viewController.title = "Notification Banner"
        viewController.setupBackButton()
        router.push(viewController: viewController)
    }

    func openModalCardHeaderPreviews() {
        let viewController = SettingsModalCardHeaderPreviewsViewController()
        viewController.title = "Modal Card Header"
        viewController.setupBackButton()
        router.push(viewController: viewController)
    }

    func openListTitleViewPreviews() {
        let viewController = SettingsListTitleViewPreviewsViewController()
        viewController.title = "List Title View"
        viewController.setupBackButton()
        router.push(viewController: viewController)
    }

    func openTabCategoriesViewPreviews() {
        let viewController = SettingsTabCategoriesViewPreviewsViewController()
        viewController.title = "Tab Categories View"
        viewController.setupBackButton()
        router.push(viewController: viewController)
    }

    func openPlaceholderViewPreviews() {
        let viewController = SettingsPlaceholderViewPreviewsViewController()
        viewController.title = "Placeholder View"
        viewController.setupBackButton()
        router.push(viewController: viewController)
    }

    func openChartPreviews() {
        let viewController = SettingsChartPreviewsViewController()
        viewController.title = "Chart"
        viewController.setupBackButton()
        router.push(viewController: viewController)
    }

    func openSeedPhrases(mnemonics: Mnemonics) {
        let configuration = SettingsListRNWalletsSeedPhrasesConfigurator(
            mnemonics: mnemonics
        )
        let module = SettingsListAssembly.module(configurator: configuration)
        module.viewController.setupBackButton()

        router.push(viewController: module.viewController)
    }

    private func exportLogs() {
        ToastPresenter.showToast(configuration: .loading)

        Task {
            do {
                let fileURL = try await Task.detached(priority: .userInitiated) {
                    try LogExporter.exportToTemporaryFile(
                        domain: nil,
                        lastHours: 2,
                        filenamePrefix: "tonkeeper_logs"
                    )
                }.value

                await MainActor.run { [weak self] in
                    ToastPresenter.hideToast()
                    guard let self else { return }
                    let activityViewController = UIActivityViewController(
                        activityItems: [fileURL],
                        applicationActivities: nil
                    )
                    self.router.rootViewController.topPresentedViewController().present(activityViewController, animated: true)
                }
            } catch {
                await MainActor.run { [weak self] in
                    ToastPresenter.hideToast()
                    self?.presentAlertController(
                        title: "Export failed",
                        message: error.localizedDescription,
                        actions: [UIAlertAction(title: "OK", style: .default)]
                    )
                }
            }
        }
    }

    func openStoreCountryCodeInput(completion: @escaping () -> Void) {
        let appInfoProvider = coreAssembly.appInfoProvider

        let alertController = UIAlertController(title: "Store country code", message: nil, preferredStyle: .alert)
        alertController.addTextField { tf in
            tf.text = appInfoProvider.overridenStoreCountryCode
        }
        alertController.addAction(
            UIAlertAction(
                title: "OK",
                style: .default,
                handler: { _ in
                    let input = alertController.textFields?[0].text
                    appInfoProvider.overrideStoreCountryCode(input?.isEmpty == true ? nil : input)
                    completion()
                }
            )
        )
        alertController.addAction(UIAlertAction(title: "Cancel", style: .cancel))

        router.rootViewController.topPresentedViewController().present(alertController, animated: true)
    }

    func openDeviceCountryCodeInput(completion: @escaping () -> Void) {
        let appInfoProvider = coreAssembly.appInfoProvider

        let alertController = UIAlertController(title: "Device country code", message: nil, preferredStyle: .alert)
        alertController.addTextField { tf in
            tf.text = appInfoProvider.overridenDeviceCountryCode
        }
        alertController.addAction(
            UIAlertAction(
                title: "OK",
                style: .default,
                handler: { _ in
                    let input = alertController.textFields?[0].text
                    appInfoProvider.overrideDeviceCountryCode((input?.isEmpty == true ? nil : input))
                    completion()
                }
            )
        )
        alertController.addAction(UIAlertAction(title: "Cancel", style: .cancel))

        router.rootViewController.topPresentedViewController().present(alertController, animated: true)
    }

    func presentTooltipFirstLaunchDatePicker(
        selectedDate: Date,
        completion: @escaping (Date) -> Void
    ) {
        let viewController = TooltipDatePickerViewController(
            selectedDate: selectedDate,
            completion: completion
        )
        let navigationController = TKNavigationController(rootViewController: viewController)
        navigationController.modalPresentationStyle = .formSheet
        router.rootViewController.topPresentedViewController().present(navigationController, animated: true)
    }
}
