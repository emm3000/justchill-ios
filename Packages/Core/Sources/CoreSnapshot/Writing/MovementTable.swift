import CoreDomain
import Foundation

/// The Movements as a table for a spreadsheet, which never comes back. `docs/product/copies.md`,
/// "The table for a spreadsheet", is its contract.
public enum MovementTable {
    /// Without it, Excel does not show the accents.
    private static let byteOrderMark = "\u{FEFF}"
    private static let columns = ["fecha", "tipo", "monto", "cuenta", "categoría", "nota"]

    public static func fileName(on day: Day) -> String {
        "justchill-movimientos-\(day.fileText).csv"
    }

    @concurrent public static func bytes(of movements: [ListedMovement]) async -> Data {
        let oldestFirst = movements.sorted {
            ($0.movement.occurredAt, $0.movement.id) < ($1.movement.occurredAt, $1.movement.id)
        }
        let lines = [columns] + oldestFirst.map(fields)
        let text = lines.map { $0.map(quotedIfNeeded).joined(separator: ",") + "\r\n" }.joined()
        return Data((byteOrderMark + text).utf8)
    }

    private static func fields(of listed: ListedMovement) -> [String] {
        let movement = listed.movement
        return [
            Day(movement.occurredAt).fileText,
            word(for: movement.type),
            solesText(movement.amount),
            listed.account.name,
            listed.category?.name ?? "",
            movement.description,
        ]
    }

    private static func word(for type: MovementType) -> String {
        switch type {
        case .spend: "Gasto"
        case .income: "Ingreso"
        }
    }

    /// `1250.50`. From whole cents: a floating point value would round a large Amount.
    private static func solesText(_ amount: Amount) -> String {
        let soles = amount.cents / Amount.centsPerSol
        let cents = amount.cents % Amount.centsPerSol
        return String(format: "%lld.%02lld", soles, cents)
    }

    /// Looks at scalars: CR and LF together are one `Character`, and so is a quote with a combining mark.
    private static func quotedIfNeeded(_ field: String) -> String {
        guard field.unicodeScalars.contains(where: { ",\"\r\n".unicodeScalars.contains($0) }) else { return field }
        var quoted = String.UnicodeScalarView()
        for scalar in field.unicodeScalars {
            if scalar == "\"" { quoted.append(scalar) }
            quoted.append(scalar)
        }
        return "\"\(String(quoted))\""
    }
}
