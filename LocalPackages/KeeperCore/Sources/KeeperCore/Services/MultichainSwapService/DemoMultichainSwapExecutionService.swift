import Foundation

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
        wallet: Wallet,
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
            wallet: wallet,
            sourceAsset: sourceAsset,
            destinationAsset: destinationAsset,
            route: route
        )
    }

    func execute(
        passcodeProvider: @escaping () async -> String?,
        wallet: Wallet,
        sourceAsset: MultichainAsset,
        destinationAsset: MultichainAsset,
        executionPlan: MultichainSwapExecutionPlan,
        approvalMode: MultichainSwapApprovalMode,
        feeMethod: MultichainSwapFeeMethod
    ) async throws(MultichainSwapExecutionFailure) -> MultichainSwapExecutionResult {
        if DemoChainConfiguration.isEnabled, executionPlan.routeId == DemoChainLedgerService.demoRouteId {
            guard let route = pendingDemoRoute else {
                throw .internal(reason: "demo swap: missing quote route")
            }
            defer { pendingDemoRoute = nil }
            return try await ledgerService.executeDemoSwap(
                wallet: wallet,
                sourceAsset: sourceAsset,
                destinationAsset: destinationAsset,
                route: route
            )
        }
        return try await base.execute(
            passcodeProvider: passcodeProvider,
            wallet: wallet,
            sourceAsset: sourceAsset,
            destinationAsset: destinationAsset,
            executionPlan: executionPlan,
            approvalMode: approvalMode,
            feeMethod: feeMethod
        )
    }
}
