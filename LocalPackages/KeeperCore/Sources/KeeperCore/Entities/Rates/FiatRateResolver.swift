import Foundation

enum FiatRateResolver {
    static func tonRate(currency: Currency, rates: [Rates.Rate]) -> Rates.Rate? {
        if let rate = rates.first(where: { $0.currency == currency }) {
            return rate
        }
        if currency == .GRAM {
            return Rates.Rate(currency: .GRAM, rate: 1, diff24h: nil)
        }
        if DemoChainConfiguration.isEnabled, let usdRate = rates.first(where: { $0.currency == .USD }) {
            return Rates.Rate(currency: currency, rate: usdRate.rate, diff24h: usdRate.diff24h)
        }
        return nil
    }

    static func jettonRate(currency: Currency, rates: [Currency: Rates.Rate]) -> Rates.Rate? {
        if let rate = rates[currency] {
            return rate
        }
        if currency == .GRAM, let gramRate = rates[.GRAM] {
            return gramRate
        }
        if let usdRate = rates[.USD] {
            if currency == .USD {
                return usdRate
            }
            if DemoChainConfiguration.isEnabled {
                return Rates.Rate(currency: currency, rate: usdRate.rate, diff24h: usdRate.diff24h)
            }
        }
        return nil
    }
}
