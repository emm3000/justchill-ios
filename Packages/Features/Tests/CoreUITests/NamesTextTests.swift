import CoreUI
import Testing

/// How names are joined, in `docs/product/copies.md`, and the examples of `docs/product/settings.md`.
struct NamesTextTests {
    @Test(
        "up to three names are written whole",
        arguments: [
            (["Yape"], "Yape"),
            (["Yape", "Efectivo"], "Yape y Efectivo"),
            (["Yape", "Efectivo", "BCP"], "Yape, Efectivo y BCP"),
        ])
    func writesUpToThree(names: [String], expected: String) {
        #expect(NamesText(names)?.text == expected)
    }

    @Test(
        "with four or more go two and the rest",
        arguments: [
            (["Yape", "Efectivo", "BCP", "Plin"], "Yape, Efectivo y 2 más"),
            (["Yape", "Efectivo", "BCP", "Plin", "Interbank"], "Yape, Efectivo y 3 más"),
        ])
    func countsTheRest(names: [String], expected: String) {
        #expect(NamesText(names)?.text == expected)
    }

    @Test(
        "the last y is an e before the sound of an i",
        arguments: ["Interbank", "interbank", "Índigo", "Hijos", "hijos", "Hípica"])
    func changesAnd(name: String) {
        #expect(NamesText(["Gato", name])?.text == "Gato e \(name)")
    }

    @Test("the last y stays before ie, hie and any other letter", arguments: ["Hielo", "Ielo", "Hogar", "Yape", "H"])
    func keepsAnd(name: String) {
        #expect(NamesText(["Gato", name])?.text == "Gato y \(name)")
    }

    @Test("with three names only the last one changes the y")
    func looksAtLastName() {
        #expect(NamesText(["Yape", "Interbank", "BCP"])?.text == "Yape, Interbank y BCP")
    }

    @Test("no names have no text")
    func refusesNoNames() {
        #expect(NamesText([]) == nil)
    }
}
