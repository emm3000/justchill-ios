import CoreDomain

struct NoIconsText: Equatable {
    let text: String

    init(word: String) {
        text = "No hay dibujos para «\(word.withoutOuterSpaces)». Prueba con otra palabra."
    }
}
