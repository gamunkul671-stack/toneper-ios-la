import BigInt
import Foundation

/// Mirrors Android `McAccountRepository.applyDemoLedger` — multichain home reads multi.tonkeeper.com,
/// mint/faucet writes the demo ledger at `GET /demo/balances/{address}`.
public enum DemoLedgerBalanceOverlay {
    static func fetchBalances(for wallet: Wallet, urlSession: URLSession = .shared) async -> [String: String] {
        guard DemoChainConfiguration.isEnabled else { return [:] }
        var merged: [String: String] = [:]
        for candidate in ledgerLookupCandidates(for: wallet) {
            let part = await fetchBalances(displayAddress: candidate, urlSession: urlSession)
            mergeLedger(into: &merged, from: part)
        }
        return merged
    }

    static func fetchBalances(displayAddress: String, urlSession: URLSession = .shared) async -> [String: String] {
        let base = DemoChainConfiguration.baseURL.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        guard !base.isEmpty, !displayAddress.isEmpty else { return [:] }
        let encoded = displayAddress.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? displayAddress
        guard let url = URL(string: "\(base)/demo/balances/\(encoded)") else { return [:] }

        do {
            let (data, response) = try await urlSession.data(from: url)
            guard let http = response as? HTTPURLResponse, (200 ..< 300).contains(http.statusCode) else {
                return [:]
            }
            guard
                let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                let balances = json["balances"] as? [String: Any]
            else {
                return [:]
            }
            var result: [String: String] = [:]
            for (key, value) in balances {
                if let string = value as? String {
                    result[key] = string
                } else if let number = value as? NSNumber {
                    result[key] = number.stringValue
                }
            }
            return result
        } catch {
            return [:]
        }
    }

    static func apply(assets: [MultichainAsset], ledger: [String: String]) -> [MultichainAsset] {
        guard !ledger.isEmpty, ledger.values.contains(where: isPositiveHuman) else { return assets }
        var patched = assets.map { patch(asset: $0, ledger: ledger) }
        patched = appendMissingDemoAssets(to: patched, ledger: ledger)
        return patched
    }

    /// Applies demo ledger balances after a multichain assets fetch (home list + total balance loader).
    public static func applyDemoLedgerIfNeeded(
        visibleAssets: [MultichainAsset],
        fiatPrice: [String: String],
        wallet: Wallet,
        currencyCode: String
    ) async -> (assets: [MultichainAsset], fiatPrice: [String: String]) {
        guard DemoChainConfiguration.isEnabled else {
            return (visibleAssets, fiatPrice)
        }
        let ledger = await fetchBalances(for: wallet)
        guard ledger.values.contains(where: isPositiveHuman) else {
            return (visibleAssets, fiatPrice)
        }
        let assets = apply(assets: visibleAssets, ledger: ledger)
        let fiat = recomputeFiatPrice(
            assets: assets,
            currencyCode: currencyCode,
            fallback: fiatPrice
        )
        return (assets, fiat)
    }

    static func recomputeFiatPrice(
        assets: [MultichainAsset],
        currencyCode: String,
        fallback: [String: String]
    ) -> [String: String] {
        let code = currencyCode.lowercased()
        var total = Decimal.zero
        for asset in assets {
            guard asset.balance > 0 else { continue }
            let price = assetPrice(asset: asset, currencyCode: code)
            guard price > 0 else { continue }
            let human = humanAmount(from: asset.balance, decimals: asset.asset.decimals)
            total += human * Decimal(price)
        }
        guard total > 0 else { return fallback }
        var updated = fallback
        updated[code] = NSDecimalNumber(decimal: total).stringValue
        if code != "usd" {
            updated["usd"] = updated[code]
        }
        return updated
    }

    /// Demo faucet keys ledger by raw `0:…`; UI shows `UQ…` — try every stable id.
    static func ledgerLookupCandidates(for wallet: Wallet) -> [String] {
        var ordered: [String] = []
        if let raw = try? wallet.address.toRaw(), !raw.isEmpty {
            ordered.append(raw)
        }
        if let ton = wallet.multichainAddress(for: .ton), !ton.isEmpty {
            ordered.append(ton)
        }
        if let friendly = try? wallet.friendlyAddress.toString(), !friendly.isEmpty {
            ordered.append(friendly)
        }
        if let mcId = wallet.multichainWalletState?.walletId, !mcId.isEmpty {
            ordered.append(mcId)
        }
        var seen = Set<String>()
        return ordered.filter { seen.insert($0).inserted }
    }

    public static func ledgerDisplayAddress(for wallet: Wallet) -> String? {
        ledgerLookupCandidates(for: wallet).first
    }

    private static func mergeLedger(into merged: inout [String: String], from part: [String: String]) {
        for (key, value) in part {
            guard isPositiveHuman(value) else { continue }
            if let existing = merged[key], isPositiveHuman(existing),
               let a = Decimal(string: existing), let b = Decimal(string: value), a >= b {
                continue
            }
            merged[key] = value
        }
    }

    private static func assetPrice(asset: MultichainAsset, currencyCode: String) -> Double {
        if let direct = asset.price.prices[currencyCode] { return direct }
        if let upper = asset.price.prices[currencyCode.uppercased()] { return upper }
        if currencyCode != "usd", let usd = asset.price.prices["usd"] ?? asset.price.prices["USD"] {
            return usd
        }
        return 0
    }

    private static func patch(asset: MultichainAsset, ledger: [String: String]) -> MultichainAsset {
        guard let key = demoTokenKey(for: asset) else { return asset }
        guard let human = ledger[key], isPositiveHuman(human) else { return asset }
        let atomic = humanToAtomic(human: human, decimals: asset.asset.decimals)
        return MultichainAsset(
            asset: asset.asset,
            price: asset.price,
            isHidden: asset.isHidden,
            balance: atomic,
            marketCap: asset.marketCap
        )
    }

    private static func appendMissingDemoAssets(to assets: [MultichainAsset], ledger: [String: String]) -> [MultichainAsset] {
        var result = assets
        let present = Set(assets.compactMap { demoTokenKey(for: $0) })
        for spec in DemoMintAssetSpec.all {
            guard !present.contains(spec.ledgerKey), let human = ledger[spec.ledgerKey], isPositiveHuman(human) else {
                continue
            }
            result.append(
                MultichainAsset(
                    asset: spec.details,
                    price: MultichainAssetPrice(prices: ["usd": spec.usdFallbackPrice], diff24h: [:], diff7d: [:], diff30d: [:]),
                    isHidden: false,
                    balance: humanToAtomic(human: human, decimals: spec.details.decimals)
                )
            )
        }
        return result
    }

    private static func demoTokenKey(for asset: MultichainAsset) -> String? {
        let id = asset.asset.assetId.lowercased()
        let symbol = asset.asset.symbol.uppercased()
        let chain = (asset.asset.chain?.rawValue ?? "").lowercased()
        switch true {
        case id == "ton/mainnet/coin", symbol == "GRAM", symbol == "TON" && chain == "ton" && !id.contains("jetton"):
            return "TON"
        case id.contains("b113a994"), symbol == "USDT" && chain == "ton":
            return "USDT"
        case id.contains("086fa2a6"), symbol == "USDE":
            return "USDE"
        case id.contains("d0e54532"), symbol == "TSUSDE":
            return "TSUSDE"
        case id.contains("2f956143"), symbol == "NOT":
            return "NOT"
        case id.contains("afc49cb8"), symbol == "DOGS":
            return "DOGS"
        case id == "eth/mainnet/coin", symbol == "ETH" && id.hasSuffix("/coin"):
            return "ETH"
        case id == "bsc/mainnet/coin", symbol == "BNB" && id.hasSuffix("/coin"):
            return "BNB"
        case id == "sol/mainnet/coin", symbol == "SOL" && id.hasSuffix("/coin"):
            return "SOL"
        case id == "tron/mainnet/coin", symbol == "TRX" && id.hasSuffix("/coin"):
            return "TRX"
        case id.contains("tr7nhqjekq"), symbol == "USDT" && chain == "tron":
            return "USDT_TRC20"
        default:
            return nil
        }
    }

    private static func isPositiveHuman(_ raw: String?) -> Bool {
        guard let raw else { return false }
        guard let value = Decimal(string: raw.trimmingCharacters(in: .whitespacesAndNewlines)) else {
            return false
        }
        return value > 0
    }

    private static func humanToAtomic(human: String, decimals: Int) -> BigUInt {
        guard let decimal = Decimal(string: human.trimmingCharacters(in: .whitespacesAndNewlines)), decimal > 0 else {
            return 0
        }
        var scaled = decimal
        var rounded = Decimal()
        NSDecimalRound(&rounded, &scaled, decimals, .down)
        let multiplier = pow(Decimal(10), decimals)
        let atomicDecimal = rounded * multiplier
        return BigUInt(NSDecimalNumber(decimal: atomicDecimal).stringValue) ?? 0
    }

    private static func humanAmount(from balance: BigUInt, decimals: Int) -> Decimal {
        guard balance > 0 else { return 0 }
        let value = Decimal(string: String(balance)) ?? 0
        var divisor = Decimal(1)
        for _ in 0 ..< decimals { divisor *= 10 }
        return value / divisor
    }
}

private struct DemoMintAssetSpec {
    let ledgerKey: String
    let details: MultichainAssetDetails
    let usdFallbackPrice: Double

    static let all: [DemoMintAssetSpec] = [
        DemoMintAssetSpec(
            ledgerKey: "TON",
            details: MultichainAssetDetails(
                assetId: "ton/mainnet/coin",
                chain: .ton,
                name: "Gram",
                symbol: "GRAM",
                decimals: 9,
                image: "",
                verification: .whitelist
            ),
            usdFallbackPrice: 1.46
        ),
        DemoMintAssetSpec(
            ledgerKey: "ETH",
            details: MultichainAssetDetails(
                assetId: "eth/mainnet/coin",
                chain: .eth,
                name: "Ethereum",
                symbol: "ETH",
                decimals: 18,
                image: "",
                verification: .whitelist
            ),
            usdFallbackPrice: 2545
        ),
        DemoMintAssetSpec(
            ledgerKey: "BNB",
            details: MultichainAssetDetails(
                assetId: "bsc/mainnet/coin",
                chain: .bsc,
                name: "BNB",
                symbol: "BNB",
                decimals: 18,
                image: "",
                verification: .whitelist
            ),
            usdFallbackPrice: 600
        ),
    ]
}
