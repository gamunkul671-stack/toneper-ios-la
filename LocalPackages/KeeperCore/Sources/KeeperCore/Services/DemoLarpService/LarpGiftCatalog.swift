import Foundation

public struct LarpGiftItem: Hashable, Sendable {
    public let id: String
    public let category: String
    public let name: String
    public let collection: String
    public let collectionAddress: String
    public let mediaType: String
    public let previewUrl: String
    public let animationUrl: String
    public let mediaUrl: String
    public let link: String

    public var lottieUrl: String {
        let candidate = animationUrl.isEmpty ? mediaUrl : animationUrl
        let lower = candidate.lowercased()
        if lower.contains("lottie") || lower.hasSuffix(".json") || lower.hasSuffix(".tgs") {
            return candidate
        }
        return ""
    }
}

public enum LarpGiftCatalog {
    private static let lock = NSLock()
    private static var cached: [LarpGiftItem]?

    public static func load() -> [LarpGiftItem] {
        lock.lock()
        defer { lock.unlock() }
        if let cached { return cached }
        let items = readFromBundle()
        cached = items
        return items
    }

    public static func search(query: String) -> [LarpGiftItem] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let all = load()
        guard !trimmed.isEmpty else { return all }
        return all.filter {
            $0.name.localizedCaseInsensitiveContains(trimmed)
                || $0.collection.localizedCaseInsensitiveContains(trimmed)
                || $0.category.localizedCaseInsensitiveContains(trimmed)
                || $0.link.localizedCaseInsensitiveContains(trimmed)
        }
    }

    private static func readFromBundle() -> [LarpGiftItem] {
        guard
            let url = Bundle.module.url(forResource: "gift-catalog", withExtension: "json"),
            let data = try? Data(contentsOf: url),
            let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
            let items = json["items"] as? [[String: Any]]
        else {
            return []
        }

        return items.compactMap { object in
            let category = (object["category"] as? String) ?? ""
            guard category.caseInsensitiveCompare("getgems") == .orderedSame else { return nil }
            return LarpGiftItem(
                id: (object["id"] as? String) ?? UUID().uuidString,
                category: category,
                name: (object["name"] as? String) ?? "",
                collection: (object["collection"] as? String) ?? "",
                collectionAddress: (object["collectionAddress"] as? String) ?? "",
                mediaType: (object["mediaType"] as? String) ?? "",
                previewUrl: (object["previewUrl"] as? String) ?? "",
                animationUrl: (object["animationUrl"] as? String) ?? "",
                mediaUrl: (object["mediaUrl"] as? String) ?? "",
                link: (object["link"] as? String) ?? ""
            )
        }
    }
}
