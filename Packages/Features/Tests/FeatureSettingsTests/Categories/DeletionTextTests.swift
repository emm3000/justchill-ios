import Testing

@testable import FeatureSettings

/// The table of `docs/product/categories.md`, "Deleting".
struct DeletionTextTests {
    @Test(
        "the question says what happens to the Movements",
        arguments: [
            (0, "Ningún movimiento la usa. No se puede deshacer."),
            (1, "1 movimiento se queda sin categoría. Su monto no cambia. No se puede deshacer."),
            (142, "142 movimientos se quedan sin categoría. Sus montos no cambian. No se puede deshacer."),
            (1_399, "1,399 movimientos se quedan sin categoría. Sus montos no cambian. No se puede deshacer."),
        ])
    func saysLoss(movements: Int, text: String) {
        #expect(DeletionText(movements: movements).text == text)
    }

    @Test("the question says when they could not be counted")
    func saysUncounted() {
        #expect(
            DeletionText(movements: nil).text
                == "No pudimos contar sus movimientos. Los que tenga se quedan sin categoría y sus montos no cambian. "
                + "No se puede deshacer.")
    }
}
