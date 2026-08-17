import FirebaseCore
import FirebaseMessaging
import FirebasePerformance
import Foundation
import TKLogging

public final class FirebaseConfigurator: NSObject {
    public static let configurator = FirebaseConfigurator()
    public private(set) static var isConfigured = false

    override private init() {}

    public func configure() {
        guard Self.shouldConfigure else {
            Log.w("Firebase skipped: GoogleService-Info.plist missing or CI stub")
            return
        }
        FirebaseApp.configure()
        Self.isConfigured = true
    }

    private static var shouldConfigure: Bool {
        guard let path = Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist"),
              let dict = NSDictionary(contentsOfFile: path) as? [String: Any],
              let appId = dict["GOOGLE_APP_ID"] as? String,
              !appId.isEmpty
        else {
            return false
        }
        if let projectId = dict["PROJECT_ID"] as? String, projectId == "tonkeeper-ci-stub" {
            return false
        }
        return true
    }
}
