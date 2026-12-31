import CoreDomain
import CoreUI
import SwiftUI

/// "Categorías": those of one type, the most used first, and the way to a new one.
public struct CategoriesScreen: View {
    @State private var model: CategoriesModel
    @Environment(\.scenePhase) private var scenePhase

    private let onOpen: (CategoryID) -> Void
    private let onNew: (CategoryType) -> Void

    /// `onNew` gets the type on screen.
    public init(
        model: CategoriesModel,
        onOpen: @escaping (CategoryID) -> Void,
        onNew: @escaping (CategoryType) -> Void
    ) {
        _model = State(initialValue: model)
        self.onOpen = onOpen
        self.onNew = onNew
    }

    public var body: some View {
        List {
            typePicker
            switch model.phase {
            case .loading:
                EmptyView()
            case .loaded(let contents, let isOutdated):
                if isOutdated {
                    Section {
                        OutdatedNotice("No pudimos volver a leer tus categorías.", onRetry: model.readAgain)
                    }
                }
                if contents.hasRows { rows(of: contents) }
                if contents.categories.isEmpty { noCategories }
            case .failed:
                CouldNotReadView("No pudimos leer tus categorías", onRetry: model.readAgain)
                    .fittingItsRow()
            }
        }
        .overlay {
            if model.phase == .loading { WaitIndicator() }
        }
        .navigationTitle(Text(verbatim: "Categorías"))
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Nueva") { onNew(model.type) }
                    .neutralTint()
                    .accessibilityLabel(Text(verbatim: "Nueva categoría"))
            }
        }
        .task(id: model.readAttempt) { await model.observe() }
        // Coming back from the page of a Category or from another tab.
        .onAppear(perform: model.comeBack)
        .onChange(of: scenePhase) { _, scenePhase in
            if scenePhase == .active { model.comeBack() }
        }
    }

    private var typePicker: some View {
        Section {
            Picker(selection: $model.type) {
                ForEach(CategoryType.inOrderOfChoice, id: \.self) { type in
                    Text(verbatim: type.groupName)
                }
            } label: {
                Text(verbatim: "Tipo")
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets())
        }
    }

    private func rows(of contents: CategoriesContents) -> some View {
        Section {
            ForEach(contents.categories, id: \.category.id, content: row)
            if let movements = contents.uncategorized {
                CountedRow(
                    symbolName: CategoryLook.noCategory.symbolName, color: CategoryLook.noCategory.color,
                    name: CoreDomain.Category?.none.nameOrNone, movements: movements)
            }
        }
    }

    private func row(_ counted: CountedCategory) -> some View {
        let look = CategoryLook(of: counted.category)
        return Button {
            onOpen(counted.category.id)
        } label: {
            CountedRow(
                symbolName: look.symbolName, color: look.color, name: counted.category.name,
                movements: counted.movements)
        }
        .neutralTint()
        .accessibilityHint(Text(verbatim: "Editar"))
    }

    private var noCategories: some View {
        ContentUnavailableView {
            Label(model.type.emptyTitle, systemImage: "square.grid.2x2")
        } description: {
            Text(verbatim: model.type.emptyText)
        } actions: {
            Button("Crear una categoría") { onNew(model.type) }
                .buttonStyle(.bordered)
                .controlSize(.large)
                .neutralTint()
        }
        .fittingItsRow()
    }
}

#if DEBUG
import CoreTesting

private struct CategoriesPreview: View {
    var categories = PreviewCategories.repository()
    var type = CategoryType.spend
    /// Reads well first, and fails a second later.
    var failsLater = false

    var body: some View {
        let model = CategoriesModel(categories: categories)
        NavigationStack {
            CategoriesScreen(model: model, onOpen: { _ in }, onNew: { _ in })
        }
        .task {
            model.type = type
            try? await Task.sleep(for: .seconds(1))
            if failsLater { categories.failReads(with: .storageFailure) }
        }
    }
}

#Preview("Gastos") {
    CategoriesPreview()
}

#Preview("Ingresos") {
    CategoriesPreview(type: .income)
}

#Preview("No Category of Gasto") {
    CategoriesPreview(categories: PreviewCategories.repository([], uncategorizedSpends: 3))
}

#Preview("No Category of Ingreso") {
    CategoriesPreview(categories: PreviewCategories.repository([]), type: .income)
}

#Preview("Loading") {
    CategoriesPreview(categories: PreviewCategories.repository(withholdsReads: true))
}

#Preview("Could not be read") {
    CategoriesPreview(categories: PreviewCategories.repository(readFailure: .storageFailure))
}

#Preview("Read before, and now it fails") {
    CategoriesPreview(failsLater: true)
}

#Preview("Very long name") {
    CategoriesPreview(categories: PreviewCategories.repository([PreviewCategories.longName]))
}

#Preview("Largest text") {
    CategoriesPreview()
        .dynamicTypeSize(.accessibility5)
}

#Preview("No Category, largest text") {
    CategoriesPreview(categories: PreviewCategories.repository([]))
        .dynamicTypeSize(.accessibility5)
}
#endif
