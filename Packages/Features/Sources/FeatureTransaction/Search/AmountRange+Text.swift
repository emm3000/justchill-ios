import CoreDomain
import CoreUI

extension AmountRange {
    /// What the filter "Monto" says while it is on: "S/ 10 a S/ 50".
    var filterText: String {
        switch self {
        case .from(let lower): "Desde \(lower.shortestText)"
        case .upTo(let upper): "Hasta \(upper.shortestText)"
        case .between(let range) where range.lowerBound == range.upperBound: range.lowerBound.shortestText
        case .between(let range): "\(range.lowerBound.shortestText) a \(range.upperBound.shortestText)"
        }
    }

    /// The end of "Nada …": "entre S/ 10 y S/ 50".
    var inSentence: String {
        switch self {
        case .from(let lower): "desde \(lower.shortestText)"
        case .upTo(let upper): "hasta \(upper.shortestText)"
        case .between(let range) where range.lowerBound == range.upperBound: "de \(range.lowerBound.shortestText)"
        case .between(let range): "entre \(range.lowerBound.shortestText) y \(range.upperBound.shortestText)"
        }
    }
}

extension Amount {
    /// "S/ 10" with no cents, and "S/ 10.50" with them.
    fileprivate var shortestText: String {
        cents.isMultiple(of: Self.centsPerSol) ? SolesText(cents / Self.centsPerSol).text : MoneyText(self).text
    }
}
