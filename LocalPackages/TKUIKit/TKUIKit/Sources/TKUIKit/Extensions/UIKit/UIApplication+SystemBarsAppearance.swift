import UIKit

public extension UIApplication {
    /// iOS 26+ system tab bar / navigation bar styling (liquid glass).
    static var useSystemBarsAppearance: Bool {
        if #available(iOS 26.0, *) {
            return true
        }
        return false
    }
}
