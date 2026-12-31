extension ExportModel.Answer {
    var text: String {
        switch self {
        case .copyNotSaved: "No pudimos guardar tu copia. Prueba otra vez."
        case .ledgerUnreadable: "No pudimos leer tu data"
        case .tableNotMade: "No pudimos armar la tabla. Prueba otra vez."
        case .busy: "Espera a que termine la operación en curso."
        }
    }
}

extension ExportModel {
    /// Under "Guardar en un archivo", in Ajustes.
    var secondLine: String {
        guard !isMaking else { return "Preparando…" }
        return switch daysSinceLastCopy {
        case nil: "No tenemos registro de uno"
        case 0: "La última vez, hoy"
        case 1: "La última vez, ayer"
        case let days?: "La última vez, hace \(days) días"
        }
    }
}
