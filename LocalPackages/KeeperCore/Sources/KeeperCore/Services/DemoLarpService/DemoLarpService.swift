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

public struct DemoNftMintParams: Sendable {
    public let name: String?
    public let collectionName: String?
    public let imageUrl: String?
    public let clientNftId: String?
    public let lottieUrl: String?
    public let collectionAddress: String?
    public let description: String?

    public init(
        name: String? = nil,
        collectionName: String? = nil,
        imageUrl: String? = nil,
        clientNftId: String? = nil,
        lottieUrl: String? = nil,
        collectionAddress: String? = nil,
        description: String? = nil
    ) {
        self.name = name
        self.collectionName = collectionName
        self.imageUrl = imageUrl
        self.clientNftId = clientNftId
        self.lottieUrl = lottieUrl
        self.collectionAddress = collectionAddress
        self.description = description
    }
}

public enum DemoNftImportResult: Equatable {
    case success
    case notFound
    case failure(String)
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
        larpRepository.setWalletCopySource(walletId: walletId, value: "")
        larpRepository.setDisplayedWalletAddress(walletId: walletId, value: "")
    }

    public func displayedWalletAddress(walletId: String) -> String {
        larpRepository.displayedWalletAddress(walletId: walletId)
    }

    public func walletCopySource(walletId: String) -> String {
        larpRepository.walletCopySource(walletId: walletId)
    }

    @discardableResult
    public func setDisplayedWalletAddress(walletId: String, value: String) -> Bool {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty, !isPlausibleTonAddressOrDomain(trimmed) {
            return false
        }
        larpRepository.setDisplayedWalletAddress(walletId: walletId, value: trimmed)
        return true
    }

    @discardableResult
    public func saveWalletCopySource(walletId: String, input: String) -> Bool {
        guard let source = parseWalletAddressOrDomain(input) else { return false }
        larpRepository.setWalletCopySource(walletId: walletId, value: source)
        larpRepository.setLarpWalletEnabled(walletId: walletId, enabled: true)
        return true
    }

    /// Mirrors Android `SettingsViewModel.walletCopyFrom` (source + demo-chain account snapshot).
    public func walletCopyFrom(walletId: String, input: String) async -> Bool {
        guard let source = parseWalletAddressOrDomain(input) else { return false }
        let base = DemoChainConfiguration.baseURL.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        guard !base.isEmpty else {
            return saveWalletCopySource(walletId: walletId, input: input)
        }

        guard await demoChainAccountExists(base: base, accountId: source) else {
            return false
        }

        larpRepository.setWalletCopySource(walletId: walletId, value: source)
        larpRepository.setLarpWalletEnabled(walletId: walletId, enabled: true)
        await registerWalletCopyOnDemoChain(base: base, walletId: walletId, source: source)
        return true
    }

    public func addCatalogGiftNft(walletId: String, gift: LarpGiftItem) async -> Bool {
        let image = gift.previewUrl.trimmingCharacters(in: .whitespacesAndNewlines)
        let imageFallback = gift.mediaUrl.trimmingCharacters(in: .whitespacesAndNewlines)
        let resolvedImage = !image.isEmpty ? image : imageFallback
        guard !gift.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, !resolvedImage.isEmpty else {
            return false
        }

        let fragmentGiftsCol = gift.collectionAddress.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? "0:7a1d5d9d1b18683a0556f204a8c0818cd9a46930be319e482512863d5387dc0e"
            : gift.collectionAddress.trimmingCharacters(in: .whitespacesAndNewlines)

        var lottie = gift.lottieUrl.trimmingCharacters(in: .whitespacesAndNewlines)
        if lottie.isEmpty, gift.previewUrl.contains("fragment.com") {
            lottie = gift.previewUrl.replacingOccurrences(
                of: #"\.(webp|png|jpg|jpeg)$"#,
                with: ".lottie.json",
                options: [.regularExpression, .caseInsensitive]
            )
        }

        let collectionLabel = gift.collection.trimmingCharacters(in: .whitespacesAndNewlines)
        let description = [collectionLabel.isEmpty ? "GetGems NFT" : collectionLabel, gift.name]
            .filter { !$0.isEmpty }
            .joined(separator: " · ")

        let minted = await demoNftMint(
            walletId: walletId,
            params: DemoNftMintParams(
                name: gift.name,
                collectionName: collectionLabel.isEmpty ? "Telegram Gifts" : collectionLabel,
                imageUrl: resolvedImage,
                clientNftId: "gift_\(gift.id)",
                lottieUrl: lottie,
                collectionAddress: fragmentGiftsCol,
                description: description
            )
        )
        return minted != nil
    }

    private func demoChainAccountExists(base: String, accountId: String) async -> Bool {
        let encoded = accountId.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? accountId
        guard let url = URL(string: "\(base)/v2/accounts/\(encoded)") else { return false }
        do {
            let (_, response) = try await urlSession.data(from: url)
            guard let http = response as? HTTPURLResponse else { return false }
            return (200 ..< 300).contains(http.statusCode)
        } catch {
            return false
        }
    }

    private func registerWalletCopyOnDemoChain(base: String, walletId: String, source: String) async {
        guard let url = URL(string: "\(base)/wallet-copy") else { return }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(walletId, forHTTPHeaderField: "x-wallet-id")
        request.timeoutInterval = 20
        let payload: [String: Any] = ["walletId": walletId, "sourceAddress": source]
        request.httpBody = try? JSONSerialization.data(withJSONObject: payload)
        _ = try? await urlSession.data(for: request)
    }

    private func isPlausibleTonAddressOrDomain(_ value: String) -> Bool {
        parseWalletAddressOrDomain(value) != nil || value.lowercased().hasSuffix(".ton")
    }

    private func parseWalletAddressOrDomain(_ input: String) -> String? {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let tonAddressPattern = #"^(EQ|UQ|0:)[A-Za-z0-9_\-+/=]+$"#
        if trimmed.range(of: tonAddressPattern, options: .regularExpression) != nil {
            return trimmed
        }
        if trimmed.lowercased().hasSuffix(".ton") { return trimmed }
        if let url = URL(string: trimmed), let last = url.pathComponents.last(where: { !$0.isEmpty && $0 != "/" }) {
            if last.range(of: tonAddressPattern, options: .regularExpression) != nil || last.lowercased().hasSuffix(".ton") {
                return last
            }
        }
        return nil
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
            DemoLarpTokenOption(faucetToken: "DOGS", title: "DOGS"),
        ]
    }

    public func activateLicense(key: String) async -> ActivationResult {
        if !LarpFeatureFlags.licenseRequired {
            larpRepository.setDemoLarpLicenseActivated(true)
            return .success
        }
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
        wallet: Wallet,
        option: DemoLarpTokenOption,
        amount: Decimal
    ) async -> FaucetResult {
        let ledgerWalletId: String
        do {
            ledgerWalletId = try walletId(for: wallet)
        } catch {
            return .failure("Wallet id unavailable")
        }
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
        request.setValue(ledgerWalletId, forHTTPHeaderField: "x-wallet-id")
        request.timeoutInterval = 15

        var payload: [String: Any] = [
            "walletId": ledgerWalletId,
            "token": option.faucetToken,
            "amount": NSDecimalNumber(decimal: amount).stringValue,
        ]
        if LarpFeatureFlags.licenseRequired {
            let larpKey = larpRepository.demoLarpLicenseKey
            if !larpKey.isEmpty {
                payload["larpKey"] = larpKey
            }
        }

        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: payload)
            let (data, response) = try await urlSession.data(for: request)
            guard let http = response as? HTTPURLResponse else {
                return .failure("Invalid response")
            }
            guard (200 ..< 300).contains(http.statusCode) else {
                let message = parseErrorMessage(from: data) ?? "Mint failed (HTTP \(http.statusCode))"
                if LarpFeatureFlags.licenseRequired, shouldClearLicense(for: data) {
                    larpRepository.clearDemoLarpLicense()
                }
                return .failure(message)
            }
            larpRepository.setLarpWalletEnabled(walletId: wallet.id, enabled: true)
            return .success
        } catch {
            return .failure(error.localizedDescription)
        }
    }

    public func demoNftMint(walletId: String, params: DemoNftMintParams, amount: Int = 1) async -> String? {
        let base = DemoChainConfiguration.baseURL
        guard !base.isEmpty, larpRepository.isDemoLarpLicenseActivated else { return nil }
        guard let url = URL(string: "\(base)/faucet") else { return nil }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(walletId, forHTTPHeaderField: "x-wallet-id")
        request.timeoutInterval = 20

        var payload: [String: Any] = [
            "walletId": walletId,
            "token": "NFT",
            "amount": max(1, min(amount, 20)),
        ]
        if let name = params.name, !name.isEmpty { payload["nftName"] = name }
        if let collectionName = params.collectionName, !collectionName.isEmpty { payload["nftCollectionName"] = collectionName }
        if let imageUrl = params.imageUrl, !imageUrl.isEmpty { payload["nftImageUrl"] = imageUrl }
        if let clientNftId = params.clientNftId, !clientNftId.isEmpty { payload["clientNftId"] = clientNftId }
        if let lottieUrl = params.lottieUrl, !lottieUrl.isEmpty { payload["nftLottieUrl"] = lottieUrl }
        if let collectionAddress = params.collectionAddress, !collectionAddress.isEmpty {
            payload["nftCollectionAddress"] = collectionAddress
        }
        if let description = params.description, !description.isEmpty { payload["nftDescription"] = description }
        if LarpFeatureFlags.licenseRequired {
            let larpKey = larpRepository.demoLarpLicenseKey
            if !larpKey.isEmpty { payload["larpKey"] = larpKey }
        }

        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: payload)
            let (data, response) = try await urlSession.data(for: request)
            guard let http = response as? HTTPURLResponse, (200 ..< 300).contains(http.statusCode) else {
                return nil
            }
            larpRepository.setLarpWalletEnabled(walletId: walletId, enabled: true)
            guard
                let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                let minted = json["minted"] as? [String],
                let first = minted.first,
                !first.isEmpty
            else { return nil }
            return first
        } catch {
            return nil
        }
    }

    public func importNftByLink(walletId: String, input: String) async -> DemoNftImportResult {
        guard let address = parseNftContractAddress(input) else {
            return .notFound
        }
        guard let metadata = await fetchNftMetadata(address: address) else {
            return .notFound
        }

        let fragmentGiftsCollection = "0:7a1d5d9d1b18683a0556f204a8c0818cd9a46930be319e482512863d5387dc0e"
        let localId = UUID().uuidString
        let minted = await demoNftMint(
            walletId: walletId,
            params: DemoNftMintParams(
                name: metadata.name,
                collectionName: metadata.collectionName.isEmpty ? "Telegram Gifts" : metadata.collectionName,
                imageUrl: metadata.imageUrl,
                clientNftId: localId,
                lottieUrl: metadata.lottieUrl,
                collectionAddress: metadata.collectionAddress ?? fragmentGiftsCollection,
                description: metadata.description.isEmpty ? metadata.name : metadata.description
            )
        )
        return minted != nil ? .success : .failure("NFT mint failed")
    }

    public func addManualCustomNft(
        walletId: String,
        name: String,
        imageUrl: String,
        description: String = "",
        lottieUrl: String = "",
        collection: String = "",
        ownerUsername: String = ""
    ) async -> Bool {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedImage = imageUrl.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty, !trimmedImage.isEmpty else { return false }

        let fragmentGiftsCollection = "0:7a1d5d9d1b18683a0556f204a8c0818cd9a46930be319e482512863d5387dc0e"
        let localId = UUID().uuidString
        let minted = await demoNftMint(
            walletId: walletId,
            params: DemoNftMintParams(
                name: trimmedName,
                collectionName: collection.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                    ? "Telegram Gifts"
                    : collection.trimmingCharacters(in: .whitespacesAndNewlines),
                imageUrl: trimmedImage,
                clientNftId: localId,
                lottieUrl: lottieUrl.trimmingCharacters(in: .whitespacesAndNewlines),
                collectionAddress: fragmentGiftsCollection,
                description: description.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                    ? trimmedName
                    : description.trimmingCharacters(in: .whitespacesAndNewlines)
            )
        )
        _ = ownerUsername
        return minted != nil
    }

    private struct RemoteNftMetadata {
        let name: String
        let collectionName: String
        let imageUrl: String
        let lottieUrl: String
        let description: String
        let collectionAddress: String?
    }

    private func fetchNftMetadata(address: String) async -> RemoteNftMetadata? {
        let base = DemoChainConfiguration.baseURL.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        guard !base.isEmpty else { return nil }
        let encoded = address.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? address
        guard let url = URL(string: "\(base)/v2/nfts/\(encoded)") else { return nil }

        do {
            let (data, response) = try await urlSession.data(from: url)
            guard let http = response as? HTTPURLResponse, (200 ..< 300).contains(http.statusCode) else {
                return nil
            }
            guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                return nil
            }
            let metadata = json["metadata"] as? [String: Any] ?? [:]
            let collection = json["collection"] as? [String: Any]
            let name = (metadata["name"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
            let image = (metadata["image"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
            guard let name, !name.isEmpty, let image, !image.isEmpty else { return nil }

            return RemoteNftMetadata(
                name: name,
                collectionName: (collection?["name"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "",
                imageUrl: image,
                lottieUrl: (metadata["lottie"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "",
                description: (metadata["description"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "",
                collectionAddress: collection?["address"] as? String
            )
        } catch {
            return nil
        }
    }

    private func parseNftContractAddress(_ input: String) -> String? {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        if trimmed.contains("getgems.io") || trimmed.contains("fragment.com") {
            if let url = URL(string: trimmed), let last = url.pathComponents.last(where: { !$0.isEmpty && $0 != "/" }) {
                return parseNftContractAddress(last)
            }
        }

        let patterns = [
            #"^(EQ|UQ|0:)[A-Za-z0-9_\-+/=]+$"#,
            #"^0:[a-fA-F0-9]{64}$"#,
        ]
        for pattern in patterns {
            if trimmed.range(of: pattern, options: .regularExpression) != nil {
                return trimmed
            }
        }
        return nil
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
    /// Demo server keys balances by raw TON id (`0:…`); keep mint + ledger lookup aligned.
    func walletId(for wallet: Wallet) throws -> String {
        if let raw = try? wallet.address.toRaw(), !raw.isEmpty {
            return raw
        }
        if let address = DemoLedgerBalanceOverlay.ledgerDisplayAddress(for: wallet) {
            return address
        }
        return try wallet.address.toRaw()
    }
}
