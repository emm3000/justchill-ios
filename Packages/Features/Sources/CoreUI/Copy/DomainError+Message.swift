import CoreDomain

extension DomainError {
    public var message: String {
        switch self {
        case .negativeAmount: "El monto no puede ser negativo."
        case .zeroAmount: "Escribe un monto mayor que cero."
        case .occurredAfterToday: "La fecha no puede ser posterior a hoy."
        case .alreadyNoted: "Ya lo habías anotado."
        case .movementNotFound: "Este movimiento ya no está."
        case .impossibleOccurredAt: "Esa fecha no existe."
        case .impossibleMonth: "Ese mes no existe."
        case .blankPersonName: "Escribe un nombre."
        case .personIsUser: "Tú no puedes ser la otra persona."
        case .interestOutOfRange: "El interés va de 0% a 100%."
        case .totalDueBelowPaid: "La deuda no puede ser menor que lo ya pagado."
        case .paymentAboveRemaining: "El pago no puede ser mayor que lo que falta."
        case .changedSinceShown: "Algo cambió mientras tanto y no se guardó. Revisa y prueba otra vez."
        case .blankName: "Escribe un nombre"
        case .accountNameTaken: "Ya tienes una con ese nombre"
        case .accountGone: "Esta cuenta ya no está"
        case .onlyAccount: "No se puede borrar: es la única que tienes. Agrega otra antes."
        case .accountInUse: "No se puede borrar: hay movimientos que dicen que pagaste con esta cuenta."
        case .categoryNameTaken: "Ya tienes una categoría con ese nombre"
        case .reservedCategoryName: "«Sin categoría» es para lo que no tiene una. Prueba con otro nombre"
        case .categoryGone: "Esta categoría ya no está"
        case .splitRefused: "No se pudo repartir. Revisa las partes y prueba otra vez."
        case .storageFailure: "No se pudo leer ni guardar en este iPhone. Inténtalo de nuevo."
        case .snapshotRefused: "No pudimos traer la copia. Lo de este teléfono no cambió."
        }
    }
}
