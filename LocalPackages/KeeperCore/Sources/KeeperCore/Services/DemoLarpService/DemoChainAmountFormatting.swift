import BigInt
import Foundation

enum DemoChainAmountFormatting {
    static func atomicToHuman(amount: BigUInt, decimals: Int) -> String {
        let text = String(amount)
        guard decimals > 0 else { return text }
        let negative = text.hasPrefix("-")
        let digits = negative ? String(text.dropFirst()) : text
        let padded = String(repeating: "0", count: max(0, decimals + 1 - digits.count)) + digits
        let whole = String(padded.dropLast(decimals))
        let fraction = String(padded.suffix(decimals)).trimmingCharacters(in: CharacterSet(charactersIn: "0"))
        let human = fraction.isEmpty ? whole : "\(whole).\(fraction)"
        return negative ? "-\(human)" : human
    }
}
