extension MessageModel.Offer {
    var shownText: String {
        hasFailed ? "No se pudo deshacer. Prueba otra vez" : text
    }
}

extension MessageModel.Notice {
    var text: String {
        switch self {
        case .done(let text): text
        case .undoFailed: "No se pudo deshacer"
        }
    }
}
