enum EditTry<Edited: Equatable>: Equatable {
    case none
    case writing(Edited)
    case failed(EditFailure)
    case done(Edited)

    var kept: Edited? {
        switch self {
        case .none, .failed: nil
        case .writing(let edited), .done(let edited): edited
        }
    }

    var failure: EditFailure? {
        if case .failed(let failure) = self { failure } else { nil }
    }
}

enum EditFailure: Equatable {
    case changedElsewhere
    case dayNotReached
    case saveFailed
    case deleteFailed

    func text(editing edited: String) -> String {
        switch self {
        case .changedElsewhere: "Algo cambió mientras editabas \(edited) y no se guardó. Revisa y prueba otra vez"
        case .dayNotReached: "Ese día aún no llega. Elige otro"
        case .saveFailed: "No se guardó. Prueba otra vez"
        case .deleteFailed: "No se borró. Prueba otra vez"
        }
    }
}
