import CoreDomain
import Testing

/// What is a change on the page of a Category. `docs/product/categories.md`, "The rules of both pages".
struct CategoryChangesTests {
    private let food = category("Comida")

    @Test("only what differs is a change")
    func keepsOnlyWhatDiffers() {
        let changes = food.changes(name: "Comida", iconID: "food", colorID: "red")

        #expect(changes == CategoryChanges(colorID: "red"))
    }

    @Test("spaces at the ends of the name are no change")
    func ignoresOuterSpaces() {
        #expect(food.changes(name: "Comida ", iconID: "food", colorID: "orange").isEmpty)
    }

    @Test("another name or another icon is a change")
    func seesNameAndIcon() {
        let changes = food.changes(name: "Almuerzos", iconID: "coffee", colorID: "orange")

        #expect(changes == CategoryChanges(name: "Almuerzos", iconID: "coffee"))
    }
}
