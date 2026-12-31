import CoreDomain
import CoreUI

extension RowReading<[Account]> {
    /// Under "Con qué pagas". Nothing while it is read the first time.
    var secondLine: String? {
        switch self {
        case .waiting: nil
        case .read(let accounts): NamesText(accounts.map(\.name))?.text ?? "Todavía no tienes ninguna"
        case .failed: "No pudimos leer con qué pagas"
        }
    }
}

extension RowReading<Amount?> {
    /// Under "Límite del mes". Nothing while it is read the first time.
    var secondLine: String? {
        switch self {
        case .waiting: nil
        case .read(nil): "Sin límite"
        case .read(let limit?): SolesText(limit: limit).text
        case .failed: "No pudimos leer tu límite"
        }
    }
}

extension RowReading<Int> {
    /// Under "Categorías", with how many there are. Nothing while it is read the first time.
    var secondLine: String? {
        switch self {
        case .waiting: nil
        case .read(0): "Todavía no tienes ninguna"
        case .read(1): "1 categoría"
        case .read(let count): "\(count) categorías"
        case .failed: "No pudimos leer tus categorías"
        }
    }
}
