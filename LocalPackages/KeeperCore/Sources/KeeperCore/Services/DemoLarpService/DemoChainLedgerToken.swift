import Foundation

/// Maps multichain assets to demo-ledger token keys (Android `demoLedgerToken`).
public enum DemoChainLedgerToken {
    public static func ledgerToken(assetId: String, symbol: String, chain: String) -> String {
        let id = assetId.lowercased()
        let sym = symbol.uppercased()
        let net = chain.lowercased()
        switch true {
        case id == "ton/mainnet/coin", sym == "GRAM", sym == "TON" && net == "ton":
            return "TON"
        case id.contains("b113a994"), sym == "USDT" && net == "ton":
            return "USDT"
        case id.contains("tr7nhqjekq"), sym == "USDT" && net == "tron":
            return "USDT_TRC20"
        case id.contains("086fa2a6"), sym == "USDE":
            return "USDE"
        case id.contains("d0e54532"), sym == "TSUSDE":
            return "TSUSDE"
        case id.contains("2f956143"), sym == "NOT":
            return "NOT"
        case id.contains("afc49cb8"), sym == "DOGS":
            return "DOGS"
        case id == "eth/mainnet/coin", sym == "ETH":
            return "ETH"
        case id == "bsc/mainnet/coin", sym == "BNB":
            return "BNB"
        case id == "sol/mainnet/coin", sym == "SOL":
            return "SOL"
        case id == "tron/mainnet/coin", sym == "TRX":
            return "TRX"
        default:
            return sym.isEmpty ? assetId : sym
        }
    }

    public static func ledgerToken(for asset: MultichainAssetDetails) -> String {
        ledgerToken(
            assetId: asset.assetId,
            symbol: asset.symbol,
            chain: asset.chain?.rawValue ?? ""
        )
    }
}
