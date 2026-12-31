import CoreDomain

/// What Buscar says when nothing passes the Filter. The tables of "Nothing found" in `docs/product/search.md`.
struct NothingFoundText: Equatable {
    /// "Nada con «gimnasio» en Transporte entre S/ 10 y S/ 50"
    let title: String
    let detail: String
    /// Nil with only a word: there is no filter to take out.
    let button: String?

    init(_ found: FoundMovements) {
        let filter = found.filter
        let asked = [
            filter.word.map { "con «\($0.text)»" },
            ChosenCategoriesText(found.categories).map { "en \($0.text)" },
            filter.amounts?.inSentence,
        ]
        title = (["Nada"] + asked.compactMap(\.self)).joined(separator: " ")

        let hasCategories = !filter.categoryIDs.isEmpty
        let everywhere: String? =
            switch (hasCategories, filter.amounts != nil) {
            case (false, false): nil
            case (true, false): "todas las categorías"
            case (false, true): "todos los montos"
            case (true, true): "todas las categorías y todos los montos"
            }
        guard let everywhere else {
            detail = "Prueba con otra palabra o con el monto exacto."
            button = nil
            return
        }
        detail =
            filter.word == nil
            ? "Busca en \(everywhere)." : "Prueba con otra palabra o busca en \(everywhere)."
        button = hasCategories && filter.amounts != nil ? "Quitar los filtros" : "Quitar el filtro"
    }
}
