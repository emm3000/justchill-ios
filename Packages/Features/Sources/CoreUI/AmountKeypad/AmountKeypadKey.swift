import CoreDomain

public enum AmountKeypadKey: Hashable, Sendable {
    case digit(Digit)
    case decimalPoint
    case delete

    static let rows: [[AmountKeypadKey]] = [
        [.digit(.one), .digit(.two), .digit(.three)],
        [.digit(.four), .digit(.five), .digit(.six)],
        [.digit(.seven), .digit(.eight), .digit(.nine)],
        [.decimalPoint, .digit(.zero), .delete],
    ]

    var accessibilityLabel: String {
        switch self {
        case .digit(let digit): String(digit.rawValue)
        case .decimalPoint: "Punto decimal"
        case .delete: "Borrar"
        }
    }
}
