import CoreDomain

/// In place of the icons, when the search finds none.
struct NoIconsText: Equatable {
    let text: String

    init(word: String) {
        text = "No hay dibujos para «\(word.withoutOuterSpaces)». Prueba con otra palabra."
    }
}
