import BigInt
import Foundation
import OperationReviewModels

final class DemoMultichainSwapExecutionService: MultichainSwapExecutionService {
    private let base: MultichainSwapExecutionService
    private let ledgerService: DemoChainLedgerService
    /// Quote amounts for the in-flight demo route (single swap confirmation at a time).
    private var pendingDemoRoute: MultichainSwapRoute?

    init(base: MultichainSwapExecutionService, ledgerService: DemoChainLedgerService) {
        self.base = base
        self.ledgerService = ledgerService
    }

    func prepareExecutionPlan(
        swapWallet: MultichainSwapWallet,
        sourceAsset: MultichainAsset,
        destinationAsset: MultichainAsset,
        route: MultichainSwapRoute
    ) async throws(MultichainSwapExecutionFailure) -> MultichainSwapExecutionPlan {
        if DemoChainConfiguration.isEnabled, DemoChainLedgerService.isDemoRoute(route) {
            pendingDemoRoute = route
            return ledgerService.makeDemoExecutionPlan(route: route)
        }
        pendingDemoRoute = nil
        return try await base.prepareExecutionPlan(
            swapWallet: swapWallet,
            sourceAsset: sourceAsset,
            destinationAsset: destinationAsset,
            route: route
        )
    }

    func execute(
        signer: MultichainTransferSigner,
        swapWallet: MultichainSwapWallet,
        sourceAsset: MultichainAsset,
        destinationAsset: MultichainAsset,
        executionPlan: MultichainSwapExecutionPlan,
        feeMethod: MultichainSwapFeeMethod,
        spendLimit: BigUInt,
        consent: OperationConsent
    ) async throws(MultichainSwapExecutionFailure) -> MultichainSwapExecutionResult {
        if DemoChainConfiguration.isEnabled, executionPlan.routeId == DemoChainLedgerService.demoRouteId {
            guard let route = pendingDemoRoute else {
                throw .internal(reason: "demo swap: missing quote route")
            }
            defer { pendingDemoRoute = nil }
            return try await ledgerService.executeDemoSwap(
                wallet: swapWallet.wallet,
                sourceAsset: sourceAsset,
                destinationAsset: destinationAsset,
                route: route
            )
        }
        return try await base.execute(
            signer: signer,
            swapWallet: swapWallet,
            sourceAsset: sourceAsset,
            destinationAsset: destinationAsset,
            executionPlan: executionPlan,
            feeMethod: feeMethod,
            spendLimit: spendLimit,
            consent: consent
        )
    }
}
