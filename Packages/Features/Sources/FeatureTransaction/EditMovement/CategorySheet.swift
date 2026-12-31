import CoreDomain
import CoreUI
import SwiftUI

struct CategorySheet: View {
    let type: MovementType
    let pickedID: CategoryID?
    let groups: (_ word: String) -> [EditMovementModel.CategoryGroup]
    let newName: (_ word: String) -> String?
    let onPick: (CoreDomain.Category?) -> Void
    let onLeaveForNew: (_ name: String?) -> Void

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
                            NewCategoryButton(name: name) { onLeaveForNew(name) }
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
            .autocorrectionDisabled()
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
            onLeaveForNew: { _ in }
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
