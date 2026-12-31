import CoreDomain
import CoreUI
import SwiftUI

/// "Categorías": those that Buscar looks in. Each tap searches by itself, and the choice stays open.
struct CategoryFilterSheet: View {
    private static let failureTitle = "No pudimos leer tus categorías"

    let model: SearchModel

    /// Gone with the sheet, so it opens with no word.
    @State private var searchedWord = ""
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                switch model.categoriesPhase {
                case .reading:
                    EmptyView()
                case .ready:
                    groups
                case .failed:
                    CouldNotReadView(Self.failureTitle, onRetry: model.readCategoriesAgain)
                        .fittingItsRow()
                }
            }
            .overlay {
                if model.categoriesPhase == .reading { WaitIndicator() }
            }
            .neutralTint()
            .searchable(
                text: $searchedWord,
                placement: .navigationBarDrawer(displayMode: .always),
                prompt: Text(verbatim: "Buscar una categoría")
            )
            .navigationTitle(Text(verbatim: "Categorías"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if !model.chosenCategoryIDs.isEmpty {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Quitar") {
                            model.removeCategories()
                            dismiss()
                        }
                        .accessibilityLabel(Text(verbatim: "Quitar el filtro"))
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Listo") { dismiss() }
                }
            }
        }
        // The page reads the Categories, so they can have failed before this opens.
        .onChange(of: model.failedCategoryReads, initial: true) {
            guard model.categoriesPhase == .failed else { return }
            AccessibilityNotification.Announcement(Self.failureTitle).post()
        }
    }

    @ViewBuilder
    private var groups: some View {
        let found = model.categoryGroups(matching: searchedWord)
        ForEach(found, id: \.type) { group in
            Section(group.type.groupName) {
                ForEach(group.categories, id: \.id, content: row)
            }
        }
        if found.isEmpty, !searchedWord.isEmpty {
            Text(verbatim: "Ninguna categoría se llama así.")
                .foregroundStyle(.secondary)
                .listRowBackground(Color.clear)
        }
    }

    private func row(_ category: CoreDomain.Category) -> some View {
        let isChosen = model.chosenCategoryIDs.contains(category.id)
        return Button {
            model.toggle(category.id)
        } label: {
            HStack {
                CategoryLabel(category: category)
                Spacer()
                if isChosen {
                    Image(systemName: "checkmark")
                        .accessibilityHidden(true)
                }
            }
        }
        .accessibilityAddTraits(isChosen ? .isSelected : [])
        .accessibilityHint(Text(verbatim: isChosen ? "Quitar" : "Elegir"))
    }
}

#if DEBUG
import CoreTesting

private struct CategoryFilterPreview: View {
    var isChosen = false
    var fails = false

    @State private var model: SearchModel?

    var body: some View {
        VStack {
            if let model {
                CategoryFilterSheet(model: model)
                    .task(id: model.categoriesAttempt) { await model.observeCategories() }
            }
        }
        .onAppear {
            let clock = FixedClock(now: SearchExample.noon)
            let categories = InMemoryCategoryRepository(categories: SearchExample.liveCategories, clock: clock)
            let model = SearchModel(
                movements: SearchExample.repository([]),
                categories: fails ? FailingCategoryRepository(failure: .storageFailure) : categories,
                clock: clock,
                timeZone: .gmt,
                pause: { _ in }
            )
            if isChosen { model.toggle(SearchExample.transport.id) }
            self.model = model
        }
    }
}

#Preview("None chosen") {
    CategoryFilterPreview()
}

#Preview("One chosen") {
    CategoryFilterPreview(isChosen: true)
}

#Preview("Could not be read") {
    CategoryFilterPreview(fails: true)
}

#Preview("Largest text") {
    CategoryFilterPreview(isChosen: true)
        .dynamicTypeSize(.accessibility5)
}
#endif
