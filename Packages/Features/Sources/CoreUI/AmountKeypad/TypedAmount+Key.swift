import CoreDomain

extension TypedAmount {
    public mutating func press(_ key: AmountKeypadKey) {
        switch key {
        case .digit(let digit): enter(digit)
        case .decimalPoint: enterDecimalPoint()
        case .delete: deleteLast()
        }
    }
}
