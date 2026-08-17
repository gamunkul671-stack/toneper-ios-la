import FirebaseCore
import FirebaseMessaging
import Foundation

public final class PushNotificationTokenProvider: NSObject, MessagingDelegate {
    public var didUpdateToken: ((String?) -> Void)?

    public func setup() {
        guard FirebaseConfigurator.isConfigured else { return }
        Messaging.messaging().delegate = self
    }

    public func getToken() async -> String? {
        guard FirebaseConfigurator.isConfigured else { return nil }
        return try? await Messaging.messaging().token()
    }

    public func messaging(
        _ messaging: Messaging,
        didReceiveRegistrationToken fcmToken: String?
    ) {
        didUpdateToken?(fcmToken)
    }
}
