import CoreDomain
import CoreTesting
import Testing

@testable import FeatureTransaction

/// The texts of the worked examples in `docs/product/search.md`.
struct SearchTextTests {
    private let transport = SearchExample.transport.id
    private let food = SearchExample.food.id
    private let salary = SearchExample.salary.id

    @Test("the summary counts and adds up Spends and Incomes apart")
    func writesSummary() throws {
        #expect(try summary("taxi") == ["3 movimientos, S/ 78.50"])
        #expect(try summary("3,200") == ["1 movimiento, +S/ 3,200.00"])
        #expect(try summary(in: [transport]) == ["2 movimientos, S/ 38.50"])
        #expect(try summary(in: [food, salary]) == ["2 movimientos", "Gastaste S/ 18.00", "Entró +S/ 3,200.00"])
    }

    @Test("only what came in has the sign and the colour of an Income")
    func signsIncomes() throws {
        #expect(try find(in: [food, salary]).summaryLines.map(\.money?.sign) == [nil, .unsigned, .positive])
        #expect(try find(in: [salary]).months.map(\.money.sign) == [.positive])
    }

    @Test("with more than 200 the summary says what it counts")
    func saysWhatIsLeftOut() throws {
        let chickens = try chickens(205, on: "2026-12-01")

        #expect(
            try find("pollo", among: chickens).leftOutText == "Solo cuenta los 200 movimientos más recientes.")
        #expect(try find("pollo", among: Array(chickens.prefix(200))).leftOutText == nil)
    }

    @Test("VoiceOver says the summary in one sentence, and what it leaves out")
    func speaksSummary() throws {
        let chickens = try chickens(205, on: "2026-12-01")

        #expect(try plain(find("taxi").spokenSummary) == "3 movimientos, gastaste S/ 78.50")
        #expect(
            try plain(find(in: [food, salary]).spokenSummary)
                == "2 movimientos, gastaste S/ 18.00, entró S/ 3,200.00")
        #expect(
            try plain(find("pollo", among: chickens).spokenSummary)
                == "200 movimientos, gastaste S/ 200.00. Solo cuenta los 200 movimientos más recientes.")
    }

    @Test("each Month has its title and its total")
    func writesMonths() throws {
        #expect(
            try months(find("taxi")) == [
                "Diciembre, 1 movimiento | S/ 12.50", "Noviembre, 1 movimiento | S/ 26.00",
                "Noviembre 2025, 1 movimiento | S/ 40.00",
            ])
        #expect(try months(find(in: [food, salary])) == ["Diciembre, 2 movimientos | S/ 18.00"])
        #expect(try months(find(in: [salary])) == ["Diciembre, 1 movimiento | +S/ 3,200.00"])
    }

    @Test("a Month cut by the 200 says that it shows the latest")
    func writesCutMonth() throws {
        let latest = try chickens(198, on: "2026-12-01")
        let twoOfNovember = try latest + chickens(2, on: "2026-11-20")
        let oneOfNovember = try latest + chickens(1, on: "2026-12-02") + chickens(1, on: "2026-11-20")
        let older = try chickens(1, on: "2026-11-05")

        #expect(try titles(twoOfNovember + older).last == "Noviembre, los 2 más recientes")
        #expect(try titles(oneOfNovember + older).last == "Noviembre, el más reciente")
        #expect(try titles(twoOfNovember + chickens(1, on: "2026-10-31")).last == "Noviembre, 2 movimientos")
    }

    @Test("VoiceOver says a Month with what was spent or what came in")
    func speaksMonth() throws {
        #expect(
            try plain(#require(find("centro").months.first).spokenText(today: SearchExample.today))
                == "Diciembre, 1 movimiento, gastaste S/ 12.50")
        #expect(
            try plain(#require(find(in: [salary]).months.first).spokenText(today: SearchExample.today))
                == "Diciembre, 1 movimiento, entró S/ 3,200.00")
    }

    @Test("a row starts its second line with the day, and leaves out the only Category chosen")
    func writesRows() throws {
        #expect(try lines(find("cafe")) == ["Martes 22 · Comida · Yape"])
        #expect(try lines(find("piso")) == ["Jueves 5 · Sin categoría · Efectivo"])
        #expect(try lines(find(in: [transport])) == ["Hoy · Efectivo", "Viernes 6 · Yape"])
        #expect(try lines(find(in: [transport, food])).first == "Hoy · Transporte · Efectivo")
        #expect(try lines(find(in: [salary])) == ["Jueves 3 · BCP"])
        #expect(try lines(find("3,200")) == ["Jueves 3 · BCP"])
    }

    @Test("VoiceOver says a row with its day, its type and its Amount")
    func speaksRow() throws {
        let found = try find("cafe")
        let coffee = try #require(found.months.first?.movements.first)

        #expect(
            plain(coffee.spokenFoundText(by: found.filter, today: SearchExample.today))
                == "Café con Ana, Martes 22, Comida, Yape, Gasto S/ 18.00")
    }

    @Test("with everything asked, nothing found says all of it")
    func writesNothingFoundWithAll() throws {
        let text = NothingFoundText(try find("gimnasio", in: [transport], from: "10", to: "50"))

        #expect(plain(text.title) == "Nada con «gimnasio» en Transporte entre S/ 10 y S/ 50")
        #expect(text.detail == "Prueba con otra palabra o busca en todas las categorías y todos los montos.")
        #expect(text.button == "Quitar los filtros")
    }

    @Test("with only a word, nothing found has no button")
    func writesNothingFoundWithWord() throws {
        let text = NothingFoundText(try find("gimnasio"))

        #expect(text.title == "Nada con «gimnasio»")
        #expect(text.detail == "Prueba con otra palabra o con el monto exacto.")
        #expect(text.button == nil)
    }

    @Test("nothing found says what to change for each filter")
    func writesNothingFoundWithFilters() throws {
        let byAmount = NothingFoundText(try find(from: "5000"))
        #expect(plain(byAmount.title) == "Nada desde S/ 5,000")
        #expect(byAmount.detail == "Busca en todos los montos.")
        #expect(byAmount.button == "Quitar el filtro")

        let byWordAndAmount = NothingFoundText(try find("taxi", from: "5000"))
        #expect(byWordAndAmount.detail == "Prueba con otra palabra o busca en todos los montos.")

        let byWordAndCategories = NothingFoundText(try find("gimnasio", in: [transport, food]))
        #expect(byWordAndCategories.title == "Nada con «gimnasio» en 2 categorías")
        #expect(byWordAndCategories.detail == "Prueba con otra palabra o busca en todas las categorías.")

        let byCategory = NothingFoundText(try find(in: [transport], among: []))
        #expect(byCategory.title == "Nada en Transporte")
        #expect(byCategory.detail == "Busca en todas las categorías.")
        #expect(byCategory.button == "Quitar el filtro")

        let byBoth = NothingFoundText(try find(in: [transport], from: "5000"))
        #expect(byBoth.detail == "Busca en todas las categorías y todos los montos.")
        #expect(byBoth.button == "Quitar los filtros")
    }

    @Test(
        "a range says its ends, on its button and in the title of nothing found",
        arguments: [
            ("10", "50", "S/ 10 a S/ 50", "entre S/ 10 y S/ 50"), ("26", "18", "S/ 18 a S/ 26", "entre S/ 18 y S/ 26"),
            ("15,5", "15.50", "S/ 15.50", "de S/ 15.50"), ("10", "10", "S/ 10", "de S/ 10"),
            ("1234", "", "Desde S/ 1,234", "desde S/ 1,234"), ("10.5", "", "Desde S/ 10.50", "desde S/ 10.50"),
            ("0", "18", "Hasta S/ 18", "hasta S/ 18"), ("", "0", "Hasta S/ 0", "hasta S/ 0"),
            ("10", "0", "Hasta S/ 10", "hasta S/ 10"),
        ])
    func writesRange(from: String, to: String, filterText: String, inSentence: String) throws {
        let range = try #require(try range(from, to))

        #expect(plain(range.filterText) == filterText)
        #expect(plain(range.inSentence) == inSentence)
    }

    @Test("the filter of Categories says the only one, or how many")
    func writesCategories() {
        #expect(ChosenCategoriesText([]) == nil)
        #expect(ChosenCategoriesText([SearchExample.transport])?.text == "Transporte")
        #expect(ChosenCategoriesText([SearchExample.transport, SearchExample.food])?.text == "2 categorías")
    }

    private func find(
        _ word: String = "", in categoryIDs: Set<CategoryID> = [], from lower: String = "", to upper: String = "",
        among movements: [Movement]? = nil
    ) throws -> FoundMovements {
        FoundMovements(
            by: MovementFilter(word: FilterWord(word), categoryIDs: categoryIDs, amounts: try range(lower, upper)),
            in: SearchExample.listed(try movements ?? SearchExample.movements()),
            liveCategories: SearchExample.liveCategories)
    }

    private func range(_ lower: String, _ upper: String) throws -> AmountRange? {
        AmountRange(from: try #require(TypedRangeEnd(lower)).amount, to: try #require(TypedRangeEnd(upper)).amount)
    }

    private func chickens(_ count: Int, on day: String) throws -> [Movement] {
        try (0..<count).map { try SearchExample.movement("\(day) \($0)", cents: 100, "pollo", on: day) }
    }

    private func summary(_ word: String = "", in categoryIDs: Set<CategoryID> = []) throws -> [String] {
        try find(word, in: categoryIDs).summaryLines.map { plain($0.text) }
    }

    private func months(_ found: FoundMovements) -> [String] {
        found.months.map { plain("\($0.title(today: SearchExample.today)) | \($0.money.text)") }
    }

    private func titles(_ movements: [Movement]) throws -> [String] {
        try find("pollo", among: movements).months.map { $0.title(today: SearchExample.today) }
    }

    private func lines(_ found: FoundMovements) -> [String] {
        found.months.flatMap(\.movements).map { $0.foundLine(by: found.filter, today: SearchExample.today) }
    }

    /// The space of an Amount does not break, and the examples are written with a plain one.
    private func plain(_ text: String) -> String {
        text.replacing("\u{00A0}", with: " ")
    }
}
