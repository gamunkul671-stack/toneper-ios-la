import Foundation

public final class LarpRepository {
    private enum Key {
        static let licenseActivated = "demo_larp_license_activated_v2_lhood"
        static let licenseKey = "demo_larp_license_key_v2_lhood"
        static let larpWalletPrefix = "larp_wallet_enabled_"
        static let hwid = "demo_larp_hwid_v1"
        static let displayedWalletPrefix = "displayed_wallet_address_"
        static let walletCopySourcePrefix = "wallet_copy_source_"
    }

    private let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    public var isDemoLarpLicenseActivated: Bool {
        if !LarpFeatureFlags.licenseRequired {
            return DemoChainConfiguration.isEnabled
        }
        return defaults.bool(forKey: Key.licenseActivated) && !demoLarpLicenseKey.isEmpty
    }

    public var demoLarpLicenseKey: String {
        get { defaults.string(forKey: Key.licenseKey)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "" }
        set {
            let normalized = newValue.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
            defaults.set(normalized, forKey: Key.licenseKey)
        }
    }

    public func setDemoLarpLicenseActivated(_ value: Bool) {
        defaults.set(value, forKey: Key.licenseActivated)
    }

    public func clearDemoLarpLicense() {
        defaults.set(false, forKey: Key.licenseActivated)
        defaults.set("", forKey: Key.licenseKey)
    }

    public func isLarpWalletEnabled(walletId: String) -> Bool {
        defaults.bool(forKey: Key.larpWalletPrefix + walletId)
    }

    public func setLarpWalletEnabled(walletId: String, enabled: Bool) {
        defaults.set(enabled, forKey: Key.larpWalletPrefix + walletId)
    }

    public var deviceHwid: String {
        if let existing = defaults.string(forKey: Key.hwid), !existing.isEmpty {
            return existing
        }
        let generated = UUID().uuidString
        defaults.set(generated, forKey: Key.hwid)
        return generated
    }

    public func displayedWalletAddress(walletId: String) -> String {
        defaults.string(forKey: Key.displayedWalletPrefix + walletId)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }

    public func setDisplayedWalletAddress(walletId: String, value: String) {
        defaults.set(value.trimmingCharacters(in: .whitespacesAndNewlines), forKey: Key.displayedWalletPrefix + walletId)
    }

    public func walletCopySource(walletId: String) -> String {
        defaults.string(forKey: Key.walletCopySourcePrefix + walletId)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }

    public func setWalletCopySource(walletId: String, value: String) {
        defaults.set(value.trimmingCharacters(in: .whitespacesAndNewlines), forKey: Key.walletCopySourcePrefix + walletId)
    }
}
