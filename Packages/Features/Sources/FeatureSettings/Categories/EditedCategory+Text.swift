import CoreDomain
import CoreUI

/// The words of the page of a Category, new or not. `docs/product/categories.md`.
extension EditedCategory {
    var title: String {
        stored?.name ?? "Categoría nueva"
    }

    /// The example in the field of the name.
    var namePrompt: String {
        if let stored { return stored.name }
        return switch type {
        case .spend: "ej. Comida"
        case .income: "ej. Sueldo"
        }
    }

    /// Under the icon, as the list will show it.
    var shownName: String {
        hasName ? name.withoutOuterSpaces : "Tu categoría"
    }

    var mainAction: String {
        guard hasName else { return "Escribe un nombre" }
        guard stored == nil else { return "Guardar cambios" }
        if let amountToSave { return "Crear y guardar \(MoneyText(amountToSave).text)" }
        return "Crear «\(name.withoutOuterSpaces)»"
    }

    /// What "¿Salir sin guardar?" says is lost.
    var lossWarning: String {
        if let stored {
            "Se pierde lo que cambiaste en «\(stored.name)»."
        } else {
            "La categoría no se crea y se pierde lo que elegiste."
        }
    }
}
