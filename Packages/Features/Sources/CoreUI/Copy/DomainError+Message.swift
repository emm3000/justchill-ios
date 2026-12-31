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
        case .storageFailure: "No se pudo leer ni guardar en este iPhone. Inténtalo de nuevo."
        case .snapshotRefused: "No pudimos traer la copia. Lo de este teléfono no cambió."
        }
    }
}
