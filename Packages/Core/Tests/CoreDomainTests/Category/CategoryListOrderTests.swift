import CoreDomain
import Testing

/// The order of the list of Categorías. `docs/product/categories.md`, "The list".
struct CategoryListOrderTests {
    @Test("most Movements first, then by name ignoring accents")
    func ordersByCountThenName() {
        let listed = [
            counted("Ropa", 0), counted("Transporte", 80), counted("Éxitos", 0), counted("Comida", 142),
        ]

        #expect(listed.inListOrder().map(\.category.name) == ["Comida", "Transporte", "Éxitos", "Ropa"])
    }

    @Test("equal counts and names are ordered by id")
    func breaksTiesByID() {
        let listed = [counted("Viajes", 1, id: "b"), counted("viajes", 1, id: "a")]

        #expect(listed.inListOrder().map(\.category.id.rawValue) == ["a", "b"])
    }

    private func counted(_ name: String, _ movements: Int, id: String? = nil) -> CountedCategory {
        let fixture = category(name)
        let renamed = CoreDomain.Category(
            id: CategoryID(id ?? name), name: name, iconID: fixture.iconID, colorID: fixture.colorID,
            type: fixture.type, createdAt: fixture.createdAt)
        return CountedCategory(category: renamed, movements: movements)
    }
}
