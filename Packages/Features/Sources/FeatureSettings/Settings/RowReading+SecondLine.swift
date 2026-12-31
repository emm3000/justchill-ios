import CoreDomain
import CoreUI

extension RowReading<[Account]> {
    var secondLine: String? {
        switch self {
        case .waiting: nil
        case .read(let accounts): NamesText(accounts.map(\.name))?.text ?? "Todavía no tienes ninguna"
        case .failed: "No pudimos leer con qué pagas"
        }
    }
}

extension RowReading<Amount?> {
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
