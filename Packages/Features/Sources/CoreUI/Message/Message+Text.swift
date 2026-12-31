extension MessageModel.Offer {
    public var shownText: String {
        switch phase {
        case .offered, .undoing: text
        case .failed: "No se pudo deshacer. Prueba otra vez"
        }
    }
}

extension MessageModel.Notice {
    public var text: String {
        switch self {
        case .done(let text): text
        case .undoFailed: "No se pudo deshacer"
        }
    }
}
