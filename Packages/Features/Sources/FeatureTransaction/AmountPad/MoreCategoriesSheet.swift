import CoreDomain
import CoreUI
import SwiftUI

/// "Más": every Category of the type, found by name, or none at all. A tap saves.
struct MoreCategoriesSheet: View {
    let type: MovementType
    let amount: Amount
    let categories: [CoreDomain.Category]
    /// The name a new Category would have, from the word. Nil when it cannot be created.
    let newName: (String) -> String?
    /// Nil for "Guardar sin categoría".
    let onTap: (CoreDomain.Category?) -> Void
    /// With the name for it, or nil for "Nueva".
    let onNew: (String?) -> Void

    /// Gone with the sheet, so "Más" opens with no word.
    @State private var searchedWord = ""
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(found, id: \.id, content: row)
                    if found.isEmpty, !searchedWord.isEmpty {
                        // Without it the row cuts the searched word off the title.
                        ContentUnavailableView.search(text: searchedWord)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    let name = newName(searchedWord)
                    NewCategoryButton(name: name) { onNew(name) }
                } header: {
                    QuestionHeader(question: title)
                }
                Section {
                    Button {
                        onTap(nil)
                    } label: {
                        Text(verbatim: "Guardar sin categoría")
                    }
                }
            }
            .neutralTint()
            // At the bottom, where the system puts it, it would cover "Guardar sin categoría".
            .searchable(
                text: $searchedWord,
                placement: .navigationBarDrawer(displayMode: .always),
                prompt: Text(verbatim: "Buscar o crear")
            )
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { CloseButton { dismiss() } }
        }
    }

    var title: String {
        guard amount > .zero else { return type.categoryQuestion }
        return "\(type.categoryQuestion) Toca y queda guardado"
    }

    private var found: [CoreDomain.Category] {
        categories.matching(searchedWord)
    }

    private func row(_ category: CoreDomain.Category) -> some View {
        Button {
            onTap(category)
        } label: {
            CategoryLabel(category: category)
        }
        .accessibilityLabel(Text(verbatim: category.spokenName(saving: amount)))
    }
}

#if DEBUG
private struct MoreCategoriesPreview: View {
    var type = MovementType.spend
    var cents: Int64 = 1_800
    var names = ["Comida", "Transporte", "Mercado", "Salud"]

    var body: some View {
        MoreCategoriesSheet(
            type: type,
            amount: (try? Amount(cents: cents)) ?? .zero,
            categories: names.map(makeCategory),
            newName: { word in word.isEmpty ? nil : word },
            onTap: { _ in },
            onNew: { _ in }
        )
    }

    private func makeCategory(_ name: String) -> CoreDomain.Category {
        CoreDomain.Category(
            id: CategoryID(name), name: name, iconID: "food", colorID: "orange", type: CategoryType(for: type),
            createdAt: Date(timeIntervalSince1970: 0))
    }
}

#Preview("Spend") {
    MoreCategoriesPreview()
}

#Preview("Income, no Amount") {
    MoreCategoriesPreview(type: .income, cents: 0, names: ["Sueldo", "Ventas"])
}

#Preview("No Categories") {
    MoreCategoriesPreview(names: [])
}

#Preview("Largest text") {
    MoreCategoriesPreview()
        .dynamicTypeSize(.accessibility5)
}
#endif
