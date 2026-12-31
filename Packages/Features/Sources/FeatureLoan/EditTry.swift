/// What came of the last try to save or to delete on a page that edits.
/// `Edited` is what the page shows: from the tap until the page is gone it stays as it was.
enum EditTry<Edited: Equatable>: Equatable {
    case none
    case writing(Edited)
    case failed(EditFailure)
    case done(Edited)

    /// Nil when the page shows what is stored now.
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

/// Why the last try wrote nothing.
enum EditFailure: Equatable {
    /// It changed since it was shown, or it no longer fits.
    case changedElsewhere
    case dayNotReached
    case saveFailed
    case deleteFailed

    /// `edited` is what the page is about: "la deuda" or "el pago".
    func text(editing edited: String) -> String {
        switch self {
        case .changedElsewhere: "Algo cambió mientras editabas \(edited) y no se guardó. Revisa y prueba otra vez"
        case .dayNotReached: "Ese día aún no llega. Elige otro"
        case .saveFailed: "No se guardó. Prueba otra vez"
        case .deleteFailed: "No se borró. Prueba otra vez"
        }
    }
}
