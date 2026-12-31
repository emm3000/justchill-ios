import CoreDomain
import CoreUI

extension LimitPadContents {
    /// Helps to choose an Amount. Nil when there is nothing to say.
    var hint: String? {
        if let spentMonthBefore {
            return "En \(MonthText(month.previous).inSentence) gastaste \(MoneyText(spentMonthBefore).text)."
        }
        return hasLimit ? nil : "Si no sabes cuánto, sigue sin límite: el próximo mes ya verás cuánto gastas."
    }

    /// Under "Usar este límite".
    var otherAction: String {
        hasLimit ? "Quitar el límite" : "Seguir sin límite"
    }

    func text(of note: LimitPadModel.Note) -> String {
        switch note {
        case .quiet:
            hasLimit
                ? "Vale desde \(MonthText(month).inSentence). Los meses de antes no cambian."
                : "No bloquea nada ni te manda avisos."
        case .missingAmount:
            hasLimit
                ? "El límite empieza en \(SolesText(1).text). Si ya no quieres uno, quítalo."
                : "El límite empieza en \(SolesText(1).text). Si no quieres uno, sigue sin límite."
        case .notSaved: "No se guardó. Prueba otra vez."
        case .notRemoved: "No se quitó. Prueba otra vez."
        }
    }
}

extension LimitPadModel.Note {
    var tone: PadLine.Tone {
        switch self {
        case .quiet: .quiet
        case .missingAmount: .attention
        case .notSaved, .notRemoved: .failure
        }
    }
}
