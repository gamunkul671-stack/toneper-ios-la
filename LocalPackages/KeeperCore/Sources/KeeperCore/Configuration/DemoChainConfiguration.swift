import Foundation

/// Demo-chain routing (Android `BuildConfig.DEMO_CHAIN_BASE_URL`).
public enum DemoChainConfiguration {
    private static let infoPlistKey = "DEMO_CHAIN_BASE_URL"
    private static let devBundleFallbackBaseURL = "http://94.156.114.31:8789"

    public static var baseURL: String {
        effectiveBaseURL
    }

    public static var isEnabled: Bool {
        !effectiveBaseURL.isEmpty
    }

    /// Demo faucet + `/demo/balances` even when Info.plist substitution failed on sideloaded LARP builds.
    public static var effectiveBaseURL: String {
        if let fromPlist = normalizedBaseURL(from: Bundle.main.object(forInfoDictionaryKey: infoPlistKey) as? String),
           !fromPlist.isEmpty {
            return fromPlist
        }
        if Bundle.main.bundleIdentifier == "com.jbig.tonkeeper.dev" {
            return devBundleFallbackBaseURL
        }
        if LarpFeatureFlags.showSettingsHub {
            return devBundleFallbackBaseURL
        }
        return ""
    }

    public static func remoteConfigBootstrapURL(useBlockFallback: Bool) -> URL {
        if isEnabled, let url = URL(string: baseURL) {
            return url
        }
        let host = useBlockFallback ? "https://block.tonkeeper.com" : "https://boot.tonkeeper.com"
        return URL(string: host)!
    }

    private static func normalizedBaseURL(from raw: String?) -> String? {
        guard let raw else { return nil }

        let trimmed = raw
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .trimmingCharacters(in: CharacterSet(charactersIn: "/"))

        guard
            let url = URL(string: trimmed),
            let host = url.host,
            !host.isEmpty
        else {
            return nil
        }

        return trimmed
    }
}
