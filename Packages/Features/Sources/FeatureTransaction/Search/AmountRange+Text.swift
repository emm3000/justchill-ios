import CoreDomain
import CoreUI

extension AmountRange {
    var filterText: String {
        switch self {
        case .from(let lower): "Desde \(lower.shortestText)"
        case .upTo(let upper): "Hasta \(upper.shortestText)"
        case .between(let range) where range.lowerBound == range.upperBound: range.lowerBound.shortestText
        case .between(let range): "\(range.lowerBound.shortestText) a \(range.upperBound.shortestText)"
        }
    }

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
    fileprivate var shortestText: String {
        cents.isMultiple(of: Self.centsPerSol) ? SolesText(cents / Self.centsPerSol).text : MoneyText(self).text
    }
}
