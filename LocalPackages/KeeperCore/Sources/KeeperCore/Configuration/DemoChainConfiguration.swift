import Foundation

/// Demo-chain routing (Android `BuildConfig.DEMO_CHAIN_BASE_URL`).
public enum DemoChainConfiguration {
    private static let infoPlistKey = "DEMO_CHAIN_BASE_URL"

    public static var baseURL: String {
        guard let raw = Bundle.main.object(forInfoDictionaryKey: infoPlistKey) as? String else {
            return ""
        }
        return raw
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .trimmingCharacters(in: CharacterSet(charactersIn: "/"))
    }

    public static var isEnabled: Bool {
        !baseURL.isEmpty
    }
}
