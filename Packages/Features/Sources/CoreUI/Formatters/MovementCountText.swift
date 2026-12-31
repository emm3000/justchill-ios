/// How many Movements something has: "1,399 movimientos", "1 movimiento" or "Sin movimientos".
public struct MovementCountText: Equatable, Sendable {
    public let text: String

    public init(_ count: Int) {
        switch count {
        case 0: text = "Sin movimientos"
        case 1: text = "1 movimiento"
        default: text = "\(MoneyText.grouped(String(count))) movimientos"
        }
    }
}
