import Foundation

/// LARP / demo-chain toggles (aligned with Android `LicenseManager.LICENSE_DISABLED`).
public enum LarpFeatureFlags {
    /// When false: no LHOOD key, no `/larp-activate` — faucet / NFT mint work without license.
    public static let licenseRequired = false

    /// Android always shows `Item.LarpHub` in settings (not gated on demo URL).
    public static let showSettingsHub = true

    /// Channel promo (`t.me/combvss`) on wallet home banners.
    public static let showChannelPromo = true
}
