import Foundation

/// LARP / demo-chain toggles (aligned with Android `LicenseManager.LICENSE_DISABLED`).
public enum LarpFeatureFlags {
    /// When false: no LHOOD key, no `/larp-activate` — faucet / NFT mint work without license.
    public static let licenseRequired = false
}
