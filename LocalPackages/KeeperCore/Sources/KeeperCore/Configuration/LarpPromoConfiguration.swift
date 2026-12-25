import Foundation

/// In-app promo aligned with Android `ChannelAdHolder` / `ChannelAdStoriesScreen`.
public enum LarpPromoConfiguration {
    public static let channelURL = URL(string: "https://t.me/combvss")!

    public static var channelPromoBanner: HomeBanner {
        HomeBanner(
            id: "larp_channel_combvss",
            title: "Join our channel",
            description: "combvss",
            image: nil,
            textColor: "#FFFFFF",
            backgroundColor: "#2481CC",
            button: HomeBanner.Button(
                title: "Зайти",
                type: .link(channelURL)
            )
        )
    }

    public static func promoBanners(appending backend: [HomeBanner]) -> [HomeBanner] {
        guard LarpFeatureFlags.showChannelPromo else { return backend }
        var merged = backend
        merged.removeAll { $0.id == channelPromoBanner.id }
        merged.insert(channelPromoBanner, at: 0)
        return merged
    }
}
