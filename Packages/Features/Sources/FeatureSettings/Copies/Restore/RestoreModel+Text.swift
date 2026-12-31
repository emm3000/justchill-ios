extension RestoreModel {
    /// Under "Desde un archivo".
    var secondLine: String {
        isBringing ? "Trayendo tu copia…" : "El que guardaste antes"
    }
}

extension RestoreModel.Answer {
    var text: String {
        switch self {
        case .notBrought: "No pudimos traer la copia. Lo de este teléfono no cambió."
        case .export(let answer): answer.text
        }
    }
}
