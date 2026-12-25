import FirebaseCore
import FirebaseMessaging
import FirebasePerformance
import Foundation

public final class FirebaseConfigurator: NSObject {
    public static let configurator = FirebaseConfigurator()

    public var isConfigured: Bool {
        FirebaseApp.app() != nil
    }

    override private init() {}

    public func configure() {
        guard !isConfigured,
              let options = FirebaseOptions.defaultOptions(),
              let apiKey = options.apiKey,
              !apiKey.isEmpty,
              !apiKey.contains("Dummy"),
              !options.googleAppID.contains("000000000000")
        else {
            return
        }
        FirebaseApp.configure(options: options)
    }
}
