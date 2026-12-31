import CoreDomain
import Testing

struct CategorySearchTests {
    private let categories = ["Comida", "Año nuevo", "Éxitos", "Mascotas"].map { category($0) }

    @Test(
        "finds a piece of a name, ignoring case and accents",
        arguments: [
            ("ida", ["Comida"]),
            ("MASCO", ["Mascotas"]),
            ("exi", ["Éxitos"]),
            (" comida ", ["Comida"]),
            ("viaje", []),
        ])
    func findsAPiece(word: String, names: [String]) {
        #expect(categories.matching(word).map(\.name) == names)
    }

    @Test("n also finds ñ")
    func findsEnyeWithN() {
        #expect(categories.matching("ano").map(\.name) == ["Año nuevo"])
    }

    @Test("an empty word finds every Category", arguments: ["", "  "])
    func findsAllWithoutAWord(word: String) {
        #expect(categories.matching(word) == categories)
    }
}
