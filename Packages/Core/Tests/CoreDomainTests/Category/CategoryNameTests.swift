import CoreDomain
import Testing

/// The name of a Category. `docs/product/categories.md`, "The rules of both pages".
struct CategoryNameTests {
    private let categories = [
        category("Comida"), category("Transporte"), category("Año"), category("Sueldo", .income),
    ]

    @Test("the spaces at the ends are removed, and there is no limit to its length")
    func trimsTheEnds() throws {
        let long = String(repeating: "a", count: 80)

        #expect(try categories.name(" \(long) ", for: nil, type: .spend) == long)
    }

    @Test("a name with only spaces is refused")
    func refusesBlank() {
        #expect(throws: DomainError.blankName) { try categories.name("  ", for: nil, type: .spend) }
    }

    @Test("two of one type cannot share a name", arguments: ["comida", "Cómida"])
    func refusesTaken(typed: String) {
        #expect(throws: DomainError.categoryNameTaken) { try categories.name(typed, for: nil, type: .spend) }
    }

    @Test("the other type does not matter")
    func allowsTheOtherType() throws {
        #expect(try categories.name("sueldo", for: nil, type: .spend) == "sueldo")
    }

    @Test("ñ makes another name")
    func keepsEnyeApart() throws {
        #expect(try categories.name("Ano", for: nil, type: .spend) == "Ano")
    }

    @Test("another Category cannot take a name with ñ in other capitals")
    func foldsTheCaseOfEnye() {
        let clothes = categories + [category("Ropa")]

        #expect(throws: DomainError.categoryNameTaken) {
            try clothes.name("AÑO", for: CategoryID("Ropa"), type: .spend)
        }
    }

    @Test("Sin categoría is reserved in both types", arguments: [CategoryType.spend, .income])
    func refusesReserved(type: CategoryType) {
        #expect(throws: DomainError.reservedCategoryName) {
            try categories.name(" sin categoria ", for: nil, type: type)
        }
    }

    @Test("a Category keeps its own name, also a reserved or repeated one from a copy")
    func allowsOwnName() throws {
        let copied = categories + [category("Sin categoría")]

        #expect(try copied.name("SIN CATEGORÍA", for: CategoryID("Sin categoría"), type: .spend) == "SIN CATEGORÍA")
        #expect(try categories.name("COMIDA", for: CategoryID("Comida"), type: .spend) == "COMIDA")
    }

    @Test("the name from the search starts with a capital")
    func capitalizesTheSearch() {
        #expect(categories.name(fromSearch: " mascotas ", type: .spend) == "Mascotas")
        #expect(categories.name(fromSearch: "comida", type: .income) == "Comida")
    }

    @Test("the name from the search is never one that the page would refuse")
    func bringsNoNameTakenByItsCapital() {
        // The capital of ß is SS, and that name is taken.
        let copied = categories + [category("SSara")]

        #expect(copied.name(fromSearch: "ßara", type: .spend) == nil)
    }

    @Test("a search that cannot be created brings no name", arguments: ["", "comida", "sin categoria"])
    func bringsNoName(word: String) {
        #expect(categories.name(fromSearch: word, type: .spend) == nil)
    }
}
