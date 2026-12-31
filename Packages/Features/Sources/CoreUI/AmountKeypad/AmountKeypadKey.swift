/// A key of the amount keypad.
public enum AmountKeypadKey: Hashable, Sendable {
    case digit(Int)
    case decimalPoint
    case delete

    /// The keys as they are laid out, top row first.
    static let rows: [[AmountKeypadKey]] = [
        [.digit(1), .digit(2), .digit(3)],
        [.digit(4), .digit(5), .digit(6)],
        [.digit(7), .digit(8), .digit(9)],
        [.decimalPoint, .digit(0), .delete],
    ]

    var accessibilityLabel: String {
        switch self {
        case .digit(let digit): String(digit)
        case .decimalPoint: "Punto decimal"
        case .delete: "Borrar"
        }
    }
}
