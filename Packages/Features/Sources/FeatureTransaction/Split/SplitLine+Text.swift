import CoreDomain
import CoreUI

extension SplitLine {
    var text: String {
        switch self {
        case .spendChanged: "El gasto cambió mientras lo repartías. Revisa las partes"
        case .notASpend: "Solo puedes repartir un gasto"
        case .sharesAboveSpend(let excess): "Las partes suman \(MoneyText(excess).text) más que el gasto"
        case .zeroShare: "Cada parte debe ser mayor a cero"
        case .zeroOwnShare: "Tu parte no puede quedar en cero"
        case .dateAfterToday: "No puedes registrar un movimiento con fecha futura"
        case .nameNotAdded(let name): "Falta agregar a \(name)"
        case .ready(let split, let accountName):
            """
            Te van a deber \(MoneyText(split.owed).text). Tu gasto baja a \(MoneyText(split.shares.own).text), \
            aunque \(accountName.map { "de \($0) " } ?? "")salieron \(MoneyText(split.originalSpend.amount).text).
            """
        }
    }

    var tone: PadLine.Tone {
        switch self {
        case .ready: .normal
        case .spendChanged, .nameNotAdded: .attention
        case .notASpend, .sharesAboveSpend, .zeroShare, .zeroOwnShare, .dateAfterToday: .failure
        }
    }
}
