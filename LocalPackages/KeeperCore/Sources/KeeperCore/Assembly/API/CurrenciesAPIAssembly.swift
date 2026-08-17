import Foundation

final class CurrenciesAPIAssembly {
    private let appInfoProvider: AppInfoProvider

    init(appInfoProvider: AppInfoProvider) {
        self.appInfoProvider = appInfoProvider
    }

    var api: CurrenciesAPI {
        CurrenciesAPIImplementation(
            urlSession: .shared,
            bootHost: apiV1BootURL,
            blockHost: apiV1BlockURL,
            appInfoProvider: appInfoProvider
        )
    }

    var apiV1BootURL: URL {
        DemoChainConfiguration.remoteConfigBootstrapURL(useBlockFallback: false)
    }

    var apiV1BlockURL: URL {
        DemoChainConfiguration.remoteConfigBootstrapURL(useBlockFallback: true)
    }
}
