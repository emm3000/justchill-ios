import CoreDomain
import CoreUI
import SwiftUI

/// "¿En qué fue?": every Category of both types, found by name, or none at all. A tap picks and closes.
struct CategorySheet: View {
    let type: MovementType
    /// Nil when the page shows no Category, and then there is none to leave.
    let pickedID: CategoryID?
    /// The groups that hold what the word finds.
    let groups: (String) -> [EditMovementModel.CategoryGroup]
    /// The name a new Category would have, from the word. Nil when it cannot be created.
    let newName: (String) -> String?
    /// Nil for "Dejar sin categoría".
    let onPick: (CoreDomain.Category?) -> Void
    /// With the name for it, or nil for "Nueva". It has to close the sheet.
    let onNew: (String?) -> Void

    /// Gone with the sheet, so it opens with no word.
    @State private var searchedWord = ""
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    if found.allSatisfy(\.categories.isEmpty), !searchedWord.isEmpty {
                        // Without it the row cuts the searched word off the title.
                        ContentUnavailableView.search(text: searchedWord)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                } header: {
                    QuestionHeader(question: type.savedCategoryQuestion)
                }
                ForEach(found, id: \.type) { group in
                    Section(group.type.groupName) {
                        ForEach(group.categories, id: \.id, content: row)
                        if group.type == type {
                            let name = newName(searchedWord)
                            NewCategoryButton(name: name) { onNew(name) }
                        }
                    }
                }
                if pickedID != nil {
                    Section {
                        Button {
                            pick(nil)
                        } label: {
                            Text(verbatim: "Dejar sin categoría")
                        }
                    }
                }
            }
            .neutralTint()
            // At the bottom, where the system puts it, it would cover "Dejar sin categoría".
            .searchable(
                text: $searchedWord,
                placement: .navigationBarDrawer(displayMode: .always),
                prompt: Text(verbatim: "Buscar o crear")
            )
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { CloseButton { dismiss() } }
        }
    }

    private var found: [EditMovementModel.CategoryGroup] {
        groups(searchedWord)
    }

    private func row(_ category: CoreDomain.Category) -> some View {
        Button {
            pick(category)
        } label: {
            HStack {
                CategoryLabel(category: category)
                Spacer()
                if category.id == pickedID {
                    Image(systemName: "checkmark")
                        .accessibilityHidden(true)
                }
            }
        }
        .accessibilityAddTraits(category.id == pickedID ? .isSelected : [])
    }

    private func pick(_ category: CoreDomain.Category?) {
        onPick(category)
        dismiss()
    }
}

#if DEBUG
private struct CategoryPreview: View {
    var type = MovementType.spend
    var pickedID: CategoryID? = PreviewLedger.food.id

    var body: some View {
        CategorySheet(
            type: type,
            pickedID: pickedID,
            groups: { _ in
                let groups = [
                    EditMovementModel.CategoryGroup(type: .spend, categories: [PreviewLedger.food]),
                    EditMovementModel.CategoryGroup(type: .income, categories: [PreviewLedger.salary]),
                ]
                return type == .spend ? groups : groups.reversed()
            },
            newName: { word in word.isEmpty ? nil : word },
            onPick: { _ in },
            onNew: { _ in }
        )
    }
}

#Preview("Spend") {
    CategoryPreview()
}

#Preview("Income with no Category") {
    CategoryPreview(type: .income, pickedID: nil)
}

#Preview("Largest text") {
    CategoryPreview()
        .dynamicTypeSize(.accessibility5)
}
#endif
