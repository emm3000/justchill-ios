extension RestoreQuestion {
    /// Nil when every row of the file lands.
    var leftOutText: String? {
        switch copy.leftOutCount {
        case 0: nil
        case 1: "No pudimos leer 1 cosa de esta copia. No vas a traerla."
        case let count:
            "No pudimos leer \(CountText(count, one: "cosa", other: "cosas").text) de esta copia. No vas a traerlas."
        }
    }

    /// Under "Guardar antes en un archivo".
    var savingLine: String {
        isPhoneSaved ? "Listo, ya guardaste lo de ahora" : "Así puedes volver a como está ahora"
    }
}

extension RestoreQuestion.Answer {
    var text: String {
        switch self {
        case .changedMeanwhile: "Algo cambió en este teléfono mientras tanto. Mira otra vez antes de reemplazar."
        case .notSaved: "No pudimos guardar el archivo. Lo de este teléfono no cambió."
        case .notComparedAgain: "No pudimos volver a revisar este teléfono. No cambió nada."
        case .notReplaced: "No se pudo reemplazar. Lo de este teléfono no cambió."
        }
    }
}
