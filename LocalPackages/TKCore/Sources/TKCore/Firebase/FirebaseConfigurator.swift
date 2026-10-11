import FirebaseCore
import FirebaseMessaging
import FirebasePerformance
import Foundation

public final class FirebaseConfigurator: NSObject {
    public static let configurator = FirebaseConfigurator()

    public static var isConfigured: Bool {
        FirebaseApp.app() != nil
    }

    override private init() {}

    public func configure() {
        guard FirebaseApp.app() == nil else { return }
        guard !Self.usesCIFirebaseStubPlist else { return }
        FirebaseApp.configure()
    }

    /// GitHub Actions and unsigned sideload builds ship a placeholder plist (see `create_firebase_stubs.sh`).
    private static var usesCIFirebaseStubPlist: Bool {
        guard let path = Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist"),
              let plist = NSDictionary(contentsOfFile: path)
        else {
            return false
        }
        return (plist["PROJECT_ID"] as? String) == "tonkeeper-ci-stub"
    }
}
