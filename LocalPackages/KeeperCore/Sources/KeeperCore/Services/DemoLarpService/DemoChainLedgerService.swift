import BigInt
import Foundation

public final class DemoChainLedgerService {
    public static let demoRouteId = "demo"

    private let larpRepository: LarpRepository
    private let urlSession: URLSession

    public init(larpRepository: LarpRepository, urlSession: URLSession = .shared) {
        self.larpRepository = larpRepository
        self.urlSession = urlSession
    }

    public static func isDemoRoute(_ route: MultichainSwapRoute) -> Bool {
        route.routeId == demoRouteId
    }

    public func walletLedgerId(for wallet: Wallet) -> String? {
        DemoLedgerBalanceOverlay.ledgerDisplayAddress(for: wallet)
    }

    /// POST `/transfer`. Returns `nil` on success, otherwise server error text.
    public func transferDetail(
        fromWalletId: String,
        toWalletId: String,
        token: String,
        amount: String,
        comment: String?
    ) async -> String? {
        guard DemoChainConfiguration.isEnabled else {
            return "Demo chain is not configured"
        }
        let base = DemoChainConfiguration.baseURL.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        guard let url = URL(string: "\(base)/transfer") else {
            return "Invalid demo server URL"
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 20

        var payload: [String: Any] = [
            "fromWalletId": fromWalletId,
            "toWalletId": toWalletId,
            "token": token,
            "amount": amount,
        ]
        if let comment, !comment.isBlank {
            payload["comment"] = comment
        }
        appendLarpKeyIfNeeded(to: &payload)

        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: payload)
            let (data, response) = try await urlSession.data(for: request)
            guard let http = response as? HTTPURLResponse else {
                return "Invalid response"
            }
            guard (200 ..< 300).contains(http.statusCode) else {
                return parseError(from: data) ?? "HTTP \(http.statusCode)"
            }
            return nil
        } catch {
            return error.localizedDescription
        }
    }

    public func swap(
        walletId: String,
        fromToken: String,
        toToken: String,
        amount: String,
        expectedToAmount: String?
    ) async -> Bool {
        guard DemoChainConfiguration.isEnabled else { return false }
        let base = DemoChainConfiguration.baseURL.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        guard let url = URL(string: "\(base)/swap") else { return false }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 20

        var payload: [String: Any] = [
            "walletId": walletId,
            "fromToken": fromToken,
            "toToken": toToken,
            "amount": amount,
        ]
        if let expectedToAmount, !expectedToAmount.isBlank {
            payload["expectedToAmount"] = expectedToAmount
        }
        appendLarpKeyIfNeeded(to: &payload)

        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: payload)
            let (_, response) = try await urlSession.data(for: request)
            guard let http = response as? HTTPURLResponse else { return false }
            return (200 ..< 300).contains(http.statusCode)
        } catch {
            return false
        }
    }

    public func makeDemoQuote(
        request: MultichainSwapQuoteRequest,
        sourceDecimals: Int,
        sourceSymbol: String,
        destinationDecimals: Int,
        destinationSymbol: String
    ) -> MultichainSwapQuote {
        let exactOutput: Bool
        let requestedAtomicAmount: BigUInt
        switch request.amount {
        case let .source(amount):
            exactOutput = false
            requestedAtomicAmount = amount
        case let .destination(amount):
            exactOutput = true
            requestedAtomicAmount = amount
        }
        let sellUsd = demoUsd(symbol: sourceSymbol)
        let buyUsd = demoUsd(symbol: destinationSymbol)
        let rate = sellUsd / max(buyUsd, 0.000_000_1)

        let sourceAtomic: BigUInt
        let destAtomic: BigUInt

        if exactOutput {
            destAtomic = requestedAtomicAmount
            let buyHuman = humanFromAtomic(destAtomic, decimals: destinationDecimals)
            let sourceHuman = buyHuman / Decimal(rate)
            sourceAtomic = atomicFromHuman(sourceHuman, decimals: sourceDecimals, rounding: .up)
        } else {
            sourceAtomic = requestedAtomicAmount
            let sellHuman = humanFromAtomic(sourceAtomic, decimals: sourceDecimals)
            destAtomic = atomicFromHuman(sellHuman * Decimal(rate), decimals: destinationDecimals, rounding: .down)
        }

        let expire = Date().addingTimeInterval(3600)
        let route = MultichainSwapRoute(
            routeId: Self.demoRouteId,
            providerRouteId: Self.demoRouteId,
            aggregator: MultichainSwapAggregator.swapsXyz.rawValue,
            routeType: "single",
            sourceAmount: String(sourceAtomic),
            estimatedDestinationAmount: String(destAtomic),
            minimumDestinationAmount: String(destAtomic),
            totalSlippageBps: 50,
            legs: [
                MultichainSwapLeg(
                    legIndex: 0,
                    type: "swap",
                    chainId: "demo",
                    chainFamily: "demo",
                    fromAsset: request.sourceAsset,
                    toAsset: request.destinationAsset,
                    fromAmount: String(sourceAtomic),
                    estimatedToAmount: String(destAtomic)
                ),
            ],
            dateExpire: expire,
            riskLevel: "low"
        )

        return MultichainSwapQuote(quoteId: "demo-\(UUID().uuidString)", routes: [route])
    }

    public func makeDemoExecutionPlan(route: MultichainSwapRoute) -> MultichainSwapExecutionPlan {
        MultichainSwapExecutionPlan(
            routeId: route.routeId,
            aggregator: .swapsXyz,
            providerRouteId: route.providerRouteId,
            payloads: .main(demoPlaceholderPayload(expire: route.dateExpire)),
            networkFees: [],
            requiresApproval: false,
            feeOptions: [
                MultichainSwapFeeOption(cost: .native([], isInsufficient: false)),
            ],
            payloadFees: MultichainSwapPayloadFees(),
            batteryPayload: nil,
            sourceAmount: route.sourceAmount
        )
    }

    public func executeDemoSwap(
        wallet: Wallet,
        sourceAsset: MultichainAsset,
        destinationAsset: MultichainAsset,
        route: MultichainSwapRoute
    ) async throws(MultichainSwapExecutionFailure) -> MultichainSwapExecutionResult {
        guard let walletId = walletLedgerId(for: wallet) else {
            throw .internal(reason: "demo swap: missing wallet address")
        }
        let fromToken = DemoChainLedgerToken.ledgerToken(for: sourceAsset.asset)
        let toToken = DemoChainLedgerToken.ledgerToken(for: destinationAsset.asset)

        let sourceAtomic = BigUInt(route.sourceAmount ?? "0") ?? 0
        let destAtomic = BigUInt(route.estimatedDestinationAmount) ?? 0

        let amount = DemoChainAmountFormatting.atomicToHuman(
            amount: sourceAtomic,
            decimals: sourceAsset.asset.decimals
        )
        let expected = DemoChainAmountFormatting.atomicToHuman(
            amount: destAtomic,
            decimals: destinationAsset.asset.decimals
        )

        let ok = await swap(
            walletId: walletId,
            fromToken: fromToken,
            toToken: toToken,
            amount: amount,
            expectedToAmount: expected
        )
        guard ok else {
            throw .internal(reason: "demo swap failed on server")
        }
        larpRepository.setLarpWalletEnabled(walletId: wallet.id, enabled: true)

        return MultichainSwapExecutionResult(
            routeId: route.routeId,
            txHash: "demo-swap",
            broadcastedPayloads: []
        )
    }

    public func markWalletAfterLedgerSuccess(wallet: Wallet) {
        larpRepository.setLarpWalletEnabled(walletId: wallet.id, enabled: true)
    }

    private func demoPlaceholderPayload(expire: Date) -> MultichainSwapPreparedPayload {
        MultichainSwapPreparedPayload(
            payloadId: "demo",
            kind: "main",
            chainId: "demo",
            chainFamily: "demo",
            payloadType: "demo",
            payload: "{}",
            humanSummary: MultichainSwapHumanSummary(
                action: "swap",
                spendAsset: "demo",
                spendAmount: "0",
                receiveAsset: "demo"
            ),
            validationStatus: "validated",
            dateExpire: expire
        )
    }

    private func demoUsd(symbol: String) -> Double {
        switch symbol.uppercased() {
        case "TON", "GRAM":
            return 5.0
        case "USDT", "USDC", "USDE", "TSUSDE":
            return 1.0
        case "ETH":
            return 3500.0
        case "SOL":
            return 180.0
        case "BNB":
            return 600.0
        case "TRX":
            return 0.25
        case "NOT":
            return 0.002
        case "DOGS":
            return 0.00125
        default:
            return 1.0
        }
    }

    private func humanFromAtomic(_ amount: BigUInt, decimals: Int) -> Decimal {
        guard amount > 0 else { return 0 }
        let value = Decimal(string: String(amount)) ?? 0
        var divisor = Decimal(1)
        for _ in 0 ..< decimals { divisor *= 10 }
        return value / divisor
    }

    private func atomicFromHuman(_ human: Decimal, decimals: Int, rounding: NSDecimalNumber.RoundingMode) -> BigUInt {
        var scaled = human
        var rounded = Decimal()
        NSDecimalRound(&rounded, &scaled, decimals, rounding)
        let multiplier = pow(Decimal(10), decimals)
        let atomicDecimal = rounded * multiplier
        return BigUInt(NSDecimalNumber(decimal: atomicDecimal).stringValue) ?? 0
    }

    private func appendLarpKeyIfNeeded(to payload: inout [String: Any]) {
        if LarpFeatureFlags.licenseRequired {
            let key = larpRepository.demoLarpLicenseKey
            if !key.isEmpty {
                payload["larpKey"] = key
            }
        } else if !larpRepository.demoLarpLicenseKey.isEmpty {
            payload["larpKey"] = larpRepository.demoLarpLicenseKey
        }
    }

    private func parseError(from data: Data) -> String? {
        guard
            let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
            let error = json["error"] as? String,
            !error.isEmpty
        else {
            return nil
        }
        return error
    }
}

private extension String {
    var isBlank: Bool {
        trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}
