import CoreUI

/// A number and its word: "1 deuda", "0 deudas" or "1,399 movimientos".
struct CountText: Equatable {
    let number: String
    let word: String

    static func movements(_ count: Int) -> CountText {
        CountText(count, one: "movimiento", other: "movimientos")
    }

    static func loans(_ count: Int) -> CountText {
        CountText(count, one: "deuda", other: "deudas")
    }

    init(_ count: Int, one: String, other: String) {
        number = SolesText(Int64(count)).number
        word = count == 1 ? one : other
    }

    var text: String {
        "\(number) \(word)"
    }
}
