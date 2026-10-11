import UIKit

public struct MontserratFont {
    public let name: String
    init(name: String) {
        self.name = name
        registerMontserratFont(named: name)
    }

    public static let medium = MontserratFont(name: "Montserrat-Medium")
    public static let semibold = MontserratFont(name: "Montserrat-SemiBold")
    public static let bold = MontserratFont(name: "Montserrat-Bold")
}

private enum MontserratFontRegistrationError: Error {
    case failedToRegisterFont
}

private func registerMontserratFont(named name: String) {
    guard UIFont(name: name, size: 1) == nil else { return }
    guard
        let fontUrl = Bundle.module.url(forResource: name, withExtension: "ttf"),
        let fontDataProvider = CGDataProvider(url: fontUrl as CFURL),
        let font = CGFont(fontDataProvider),
        CTFontManagerRegisterGraphicsFont(font, nil)
    else {
        fatalError("Failed to register Montserrat font: \(name)")
    }
}
