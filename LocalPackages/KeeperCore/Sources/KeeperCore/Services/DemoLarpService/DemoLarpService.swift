import Foundation
import UIKit

public struct DemoLarpTokenOption: Hashable {
    public let faucetToken: String
    public let title: String

    public init(faucetToken: String, title: String) {
        self.faucetToken = faucetToken
        self.title = title
    }
}

public final class DemoLarpService {
    public enum ActivationResult: Equatable {
        case success
        case alreadyUsed
        case invalid(hint: String?)
        case networkError(String?)
    }

    public enum FaucetResult: Equatable {
        case success
        case failure(String)
    }

    private static let keyPattern = #"^LHOOD-[A-Z0-9]{3}-[A-Z0-9]{3}$"#

    private let larpRepository: LarpRepository
    private let urlSession: URLSession

    public init(larpRepository: LarpRepository, urlSession: URLSession = .shared) {
        self.larpRepository = larpRepository
        self.urlSession = urlSession
    }

    public var isLicenseActivated: Bool {
        larpRepository.isDemoLarpLicenseActivated
    }

    public var storedLicenseKey: String {
        larpRepository.demoLarpLicenseKey
    }

    public func isLarpWalletEnabled(walletId: String) -> Bool {
        larpRepository.isLarpWalletEnabled(walletId: walletId)
    }

    public func clearDemoLarpLicense() {
        larpRepository.clearDemoLarpLicense()
    }

    public func clearDemoTokenBalances(walletId: String) {
        larpRepository.setLarpWalletEnabled(walletId: walletId, enabled: false)
    }

    public var mintTokenOptions: [DemoLarpTokenOption] {
        [
            DemoLarpTokenOption(faucetToken: "TON", title: "TON"),
            DemoLarpTokenOption(faucetToken: "USDT", title: "USDT"),
            DemoLarpTokenOption(faucetToken: "USDT_TRC20", title: "USDT TRC20"),
            DemoLarpTokenOption(faucetToken: "ETH", title: "ETH"),
            DemoLarpTokenOption(faucetToken: "BNB", title: "BNB"),
            DemoLarpTokenOption(faucetToken: "SOL", title: "SOL"),
            DemoLarpTokenOption(faucetToken: "TRX", title: "TRX"),
            DemoLarpTokenOption(faucetToken: "USDE", title: "USDe"),
            DemoLarpTokenOption(faucetToken: "NOT", title: "NOT"),
        ]
    }

    public func activateLicense(key: String) async -> ActivationResult {
        let base = DemoChainConfiguration.baseURL
        guard !base.isEmpty else {
            return .networkError("Demo server is not configured")
        }

        let normalized = normalizeKey(key)
        guard normalized.range(of: Self.keyPattern, options: .regularExpression) != nil else {
            return .invalid(hint: "Format: LHOOD-XXX-XXX")
        }

        guard let url = URL(string: "\(base)/larp-activate") else {
            return .networkError("Invalid demo server URL")
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 15

        let device = UIDevice.current
        let payload: [String: Any] = [
            "key": normalized,
            "app": "larp-keeper",
            "hwid": larpRepository.deviceHwid,
            "deviceLabel": "\(device.model) \(device.systemName)".trimmingCharacters(in: .whitespaces),
        ]

        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: payload)
            let (data, response) = try await urlSession.data(for: request)
            guard let http = response as? HTTPURLResponse else {
                return .networkError("Invalid response")
            }
            switch http.statusCode {
            case 200 ..< 300:
                larpRepository.demoLarpLicenseKey = normalized
                larpRepository.setDemoLarpLicenseActivated(true)
                return .success
            case 409:
                return .alreadyUsed
            default:
                let hint = parseHint(from: data)
                return .invalid(hint: hint ?? "Invalid key (HTTP \(http.statusCode))")
            }
        } catch {
            return .networkError(error.localizedDescription)
        }
    }

    public func faucetDemoToken(
        walletId: String,
        option: DemoLarpTokenOption,
        amount: Decimal
    ) async -> FaucetResult {
        let base = DemoChainConfiguration.baseURL
        guard !base.isEmpty else {
            return .failure("Demo chain URL is not configured")
        }
        guard larpRepository.isDemoLarpLicenseActivated else {
            return .failure("Activate LARP key first")
        }
        guard amount > 0 else {
            return .failure("Enter amount greater than zero")
        }

        guard let url = URL(string: "\(base)/faucet") else {
            return .failure("Invalid demo server URL")
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(walletId, forHTTPHeaderField: "x-wallet-id")
        request.timeoutInterval = 15

        var payload: [String: Any] = [
            "walletId": walletId,
            "token": option.faucetToken,
            "amount": NSDecimalNumber(decimal: amount).stringValue,
        ]
        let larpKey = larpRepository.demoLarpLicenseKey
        if !larpKey.isEmpty {
            payload["larpKey"] = larpKey
        }

        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: payload)
            let (data, response) = try await urlSession.data(for: request)
            guard let http = response as? HTTPURLResponse else {
                return .failure("Invalid response")
            }
            guard (200 ..< 300).contains(http.statusCode) else {
                let message = parseErrorMessage(from: data) ?? "Mint failed (HTTP \(http.statusCode))"
                if shouldClearLicense(for: data) {
                    larpRepository.clearDemoLarpLicense()
                }
                return .failure(message)
            }
            larpRepository.setLarpWalletEnabled(walletId: walletId, enabled: true)
            return .success
        } catch {
            return .failure(error.localizedDescription)
        }
    }

    private func normalizeKey(_ raw: String) -> String {
        raw
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .uppercased()
            .replacingOccurrences(of: " ", with: "")
    }

    private func parseHint(from data: Data) -> String? {
        guard
            let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
            let error = json["error"] as? String
        else { return nil }
        switch error {
        case "key_already_used":
            return "This key was already used"
        case "key_expired":
            return "Subscription expired"
        default:
            return (json["hint"] as? String).flatMap { $0.isEmpty ? nil : $0 }
        }
    }

    private func parseErrorMessage(from data: Data) -> String? {
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return nil
        }
        if let hint = json["hint"] as? String, !hint.isEmpty { return hint }
        if let error = json["error"] as? String, !error.isEmpty { return error }
        return nil
    }

    private func shouldClearLicense(for data: Data) -> Bool {
        guard
            let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
            let error = json["error"] as? String
        else { return false }
        return [
            "larp_key_invalid",
            "larp_key_required",
            "larp_key_not_activated",
            "key_expired",
            "key_bound_to_other_wallet",
        ].contains(error)
    }
}

public extension DemoLarpService {
    func walletId(for wallet: Wallet) throws -> String {
        try wallet.address.toRaw()
    }
}
