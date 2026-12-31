import Testing

@testable import FeatureSettings

/// `docs/product/categories.md`, "The search".
struct NoIconsTextTests {
    @Test("it quotes the word without the spaces at its ends", arguments: ["dinosaurio", " dinosaurio "])
    func quotesWord(word: String) {
        #expect(NoIconsText(word: word).text == "No hay dibujos para «dinosaurio». Prueba con otra palabra.")
    }
}
