import CoreDomain
import Testing

/// The colours, the icons and their search. `docs/product/categories.md`, "Colours" and "Icons".
struct CategoryLooksTests {
    @Test("the ten colours are offered in their order")
    func offersTenColours() {
        #expect(
            CategoryColor.allCases.map(\.rawValue)
                == ["red", "orange", "yellow", "green", "teal", "blue", "purple", "pink", "brown", "gray"])
    }

    @Test("a colour that nobody knows is gray")
    func showsUnknownColourAsGray() {
        #expect(CategoryColor(colorID: "turquoise") == .gray)
        #expect(CategoryColor(colorID: "teal") == .teal)
    }

    @Test("the catalogue holds each icon id once")
    func holdsEachIconOnce() {
        #expect(CategoryIcon.all.count == 70)
        #expect(Set(CategoryIcon.all.map(\.id)).count == 70)
        #expect(CategoryIcon.all.first?.id == "food")
        #expect(CategoryIcon.all.last?.id == "settings")
    }

    @Test(
        "the search looks at the name and the words, ignoring case and accents",
        arguments: [
            ("perro", ["pets"]), ("agua", ["water", "water_service"]), ("RESTAURANTE", ["food"]),
            (" nino ", ["baby"]), ("dinosaurio", []),
        ])
    func searches(word: String, ids: [String]) {
        #expect(CategoryIcon.matching(word).map(\.id) == ids)
    }

    @Test("with nothing typed every icon is there")
    func showsEveryIcon() {
        #expect(CategoryIcon.matching("  ") == CategoryIcon.all)
    }
}
