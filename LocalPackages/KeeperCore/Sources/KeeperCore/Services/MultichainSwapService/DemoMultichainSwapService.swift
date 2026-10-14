import Foundation

final class DemoMultichainSwapService: MultichainSwapService {
    private let base: MultichainSwapService
    private let ledgerService: DemoChainLedgerService

    init(base: MultichainSwapService, ledgerService: DemoChainLedgerService) {
        self.base = base
        self.ledgerService = ledgerService
    }

    func listCrossSwapAssets(query: MultichainSwapAssetsQuery) async throws -> [MultichainSwapAsset] {
        try await base.listCrossSwapAssets(query: query)
    }

    func getCrossSwapAsset(assetId: String) async throws -> MultichainSwapAsset {
        try await base.getCrossSwapAsset(assetId: assetId)
    }

    func getCrossSwapConfig(
        walletId: String,
        fromAssetId: String?,
        toAssetId: String?
    ) async throws -> MultichainSwapConfig {
        try await base.getCrossSwapConfig(walletId: walletId, fromAssetId: fromAssetId, toAssetId: toAssetId)
    }

    func createCrossSwapQuote(
        request: MultichainSwapQuoteRequest,
        walletId: String?
    ) async throws(MultichainSwapAPIError) -> MultichainSwapQuote {
        guard DemoChainConfiguration.isEnabled else {
            return try await base.createCrossSwapQuote(request: request, walletId: walletId)
        }
        let sourceAsset: MultichainSwapAsset
        let destinationAsset: MultichainSwapAsset
        do {
            async let source = base.getCrossSwapAsset(assetId: request.sourceAsset)
            async let destination = base.getCrossSwapAsset(assetId: request.destinationAsset)
            sourceAsset = try await source
            destinationAsset = try await destination
        } catch {
            throw .unknown(statusCode: -1)
        }
        return ledgerService.makeDemoQuote(
            request: request,
            sourceDecimals: sourceAsset.decimals,
            sourceSymbol: sourceAsset.symbol,
            destinationDecimals: destinationAsset.decimals,
            destinationSymbol: destinationAsset.symbol
        )
    }

    func prepareCrossSwapRoute(
        routeId: String,
        request: MultichainSwapPrepareRouteRequest?,
        walletId: String?
    ) async throws -> MultichainSwapPrepare {
        if DemoChainConfiguration.isEnabled, routeId == DemoChainLedgerService.demoRouteId {
            return MultichainSwapPrepare(
                routeId: routeId,
                providerRouteId: DemoChainLedgerService.demoRouteId,
                payloads: []
            )
        }
        return try await base.prepareCrossSwapRoute(routeId: routeId, request: request, walletId: walletId)
    }
}
