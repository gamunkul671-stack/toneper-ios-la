import Foundation

extension BootConfigurations {
    func applyingDemoChainIfNeeded() -> BootConfigurations {
        guard DemoChainConfiguration.isEnabled else { return self }
        let base = DemoChainConfiguration.baseURL
        return BootConfigurations(
            mainnet: mainnet.applyingDemoChain(base: base),
            testnet: testnet.applyingDemoChain(base: base)
        )
    }
}

extension BootConfiguration.Flags {
    func applyingDemoChainSwapEnabled() -> BootConfiguration.Flags {
        BootConfiguration.Flags(
            isSwapDisable: false,
            stakingDisabled: stakingDisabled,
            tronDisabled: tronDisabled,
            trxOnlyRegion: trxOnlyRegion,
            batteryDisabled: batteryDisabled,
            gaslessDisabled: gaslessDisabled,
            usdeDisabled: usdeDisabled,
            exchangeMethodsDisabled: exchangeMethodsDisabled,
            dappsDisabled: dappsDisabled,
            storiesDisabled: storiesDisabled,
            onboardingStoryDisabled: onboardingStoryDisabled,
            nftsDisabled: nftsDisabled,
            nativeSwapDisabled: false,
            perpsEnabled: perpsEnabled,
            txValidationEnabled: txValidationEnabled
        )
    }
}

extension BootConfiguration {
    func applyingDemoChain(base: String) -> BootConfiguration {
        let swapWidget = URL(string: "https://swap-widget.tonkeeper.com")
        return BootConfiguration(
            tonapiV2Endpoint: base,
            tonapiTestnetHost: base,
            tonAPISSEEndpointV2: base,
            batteryHost: base,
            tonApiV2Key: "",
            tonConnectBridge: base,
            mercuryoSecret: mercuryoSecret,
            supportLink: supportLink,
            directSupportUrl: directSupportUrl,
            tonkeeperNewsUrl: tonkeeperNewsUrl,
            stonfiUrl: swapWidget ?? stonfiUrl,
            webSwapsUrl: webSwapsUrl,
            faqUrl: faqUrl,
            stakingInfoUrl: stakingInfoUrl,
            isBatteryBeta: isBatteryBeta,
            accountExplorer: accountExplorer,
            transactionExplorer: transactionExplorer,
            nftOnExplorerUrl: nftOnExplorerUrl,
            batteryMeanFees: batteryMeanFees,
            batteryReservedAmount: batteryReservedAmount,
            batteryMeanPriceSwap: batteryMeanPriceSwap,
            batteryMeanPriceJetton: batteryMeanPriceJetton,
            batteryMeanPriceNFT: batteryMeanPriceNFT,
            batteryMeanPriceTRCMin: batteryMeanPriceTRCMin,
            batteryMeanPriceTRCMax: batteryMeanPriceTRCMax,
            batteryMaxInputAmount: batteryMaxInputAmount,
            batteryRefundEndpoint: batteryRefundEndpoint,
            disableBattery: disableBattery,
            disableBatterySend: disableBatterySend,
            disableBatteryCryptoRechargeModule: disableBatteryCryptoRechargeModule,
            disableBatteryPromoModule: disableBatteryPromoModule,
            flags: flags.applyingDemoChainSwapEnabled(),
            stories: stories,
            reportAmount: reportAmount,
            stakingEnabledProviders: stakingEnabledProviders,
            qrScannerExtensions: qrScannerExtensions,
            region: region,
            tronApiUrl: tronApiUrl,
            tronSwapUrl: tronSwapUrl,
            tronSwapTitle: tronSwapTitle,
            tonkeeperApiUrl: base,
            aptabaseEndpoint: aptabaseEndpoint,
            multichainHelpUrl: multichainHelpUrl,
            multichain: multichain,
            trading: trading,
            keeperEarn: keeperEarn,
            explorers: explorers,
            earnUrl: earnUrl,
            earnFeaturedVaults: earnFeaturedVaults,
            perpsSecurity: perpsSecurity,
            featureAccess: featureAccess
        )
    }
}
