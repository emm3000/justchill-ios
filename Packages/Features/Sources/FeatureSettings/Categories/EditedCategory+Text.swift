import CoreDomain
import CoreUI

extension EditedCategory {
    var title: String {
        stored?.name ?? "Categoría nueva"
    }

    var namePrompt: String {
        if let stored { return stored.name }
        return switch type {
        case .spend: "ej. Comida"
        case .income: "ej. Sueldo"
        }
    }

    var shownName: String {
        hasName ? name.withoutOuterSpaces : "Tu categoría"
    }

    var mainAction: String {
        guard hasName else { return "Escribe un nombre" }
        guard stored == nil else { return "Guardar cambios" }
        if let amountToSave { return "Crear y guardar \(MoneyText(amountToSave).text)" }
        return "Crear «\(name.withoutOuterSpaces)»"
    }

    var lossWarning: String {
        if let stored {
            "Se pierde lo que cambiaste en «\(stored.name)»."
        } else {
            "La categoría no se crea y se pierde lo que elegiste."
        }
    }
}
