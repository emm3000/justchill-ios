import CoreDomain
import CoreUI
import SwiftUI

/// The page of a Category, new or not: its name, its colour, its icon, and deleting it.
public struct CategoryFormScreen: View {
    @State private var model: CategoryFormModel
    @State private var isAskingToLeave = false
    @State private var isAskingToDelete = false
    @FocusState private var isNameFocused: Bool
    @Environment(\.dismiss) private var dismiss

    private let onCreated: (CoreDomain.Category) -> Void
    private let onSaved: () -> Void
    private let onDeleted: (CoreDomain.Category) -> Void

    /// Each closure has to close the page. `onDeleted` gets the Category as it was stored. A new one only needs
    /// `onCreated`.
    public init(
        model: CategoryFormModel,
        onCreated: @escaping (CoreDomain.Category) -> Void,
        onSaved: @escaping () -> Void = {},
        onDeleted: @escaping (CoreDomain.Category) -> Void = { _ in }
    ) {
        _model = State(initialValue: model)
        self.onCreated = onCreated
        self.onSaved = onSaved
        self.onDeleted = onDeleted
    }

    public var body: some View {
        page
            .navigationTitle(Text(verbatim: model.edited?.title ?? "Categoría"))
            .navigationBarTitleDisplayMode(.inline)
            .askingBeforeLeaving(
                holdsBack: model.hasChanges || !model.acceptsTaps, acceptsTaps: model.acceptsTaps, onLeave: leave
            )
            .confirmationDialog("¿Salir sin guardar?", isPresented: $isAskingToLeave, titleVisibility: .visible) {
                Button("Salir sin guardar", role: .destructive) { dismiss() }
                Button("Seguir editando", role: .cancel) {}
            } message: {
                Text(verbatim: model.edited?.lossWarning ?? "")
            }
            .sheet(isPresented: $isAskingToDelete, onDismiss: model.deletionClosed, content: deletionSheet)
            .onChange(of: model.edited == nil) { _, isNotShown in
                guard isNotShown else { return }
                isAskingToLeave = false
                isAskingToDelete = false
            }
            .task(id: model.readAttempt) { await model.observe() }
    }

    @ViewBuilder
    private var page: some View {
        switch model.phase {
        case .loading:
            WaitIndicator()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .loaded(let edited):
            form(for: edited)
                .disabled(!model.acceptsTaps)
        case .gone:
            ContentUnavailableView {
                Label(DomainError.categoryGone.message, systemImage: "trash")
            } description: {
                Text(verbatim: "La borraste, o trajiste una copia que no la tenía.")
            } actions: {
                Button("Ver mis categorías") { dismiss() }
                    .buttonStyle(.bordered)
                    .controlSize(.large)
                    .neutralTint()
            }
        case .failed:
            CouldNotReadView("No pudimos leer esta categoría", onRetry: model.readAgain)
        }
    }

    private func form(for edited: EditedCategory) -> some View {
        ScrollViewReader { scroll in
            Form {
                look(of: edited)
                nameSection(edited)
                Section {
                    ColorGrid(pickedID: edited.colorID, onPick: model.pick)
                } header: {
                    SectionHeader(title: "Color")
                }
                IconSection(edited: edited, onPick: model.pick)
                if edited.stored != nil {
                    Section {
                        Button("Borrar categoría", role: .destructive) { isAskingToDelete = true }
                            // The neutral tint of the form would hide that it is destructive.
                            .tint(.red)
                    }
                }
            }
            .neutralTint()
            .safeAreaInset(edge: .bottom) {
                SaveBar(
                    answer: answer(.overMainAction), title: edited.mainAction, canSave: edited.canSave, onSave: save)
            }
            .onChange(of: model.answer) { _, answer in
                if answer?.place == .underName { withAnimation { scroll.scrollTo(Self.nameSectionID) } }
            }
        }
        .onAppear {
            if edited.stored == nil, !edited.hasName { isNameFocused = true }
        }
    }

    private static let nameSectionID = "name"

    private func look(of edited: EditedCategory) -> some View {
        let look = CategoryLook(iconID: edited.iconID, colorID: edited.colorID)
        return Section {
            VStack(spacing: 8) {
                Image(systemName: look.symbolName)
                    .font(.largeTitle)
                    .foregroundStyle(look.color)
                Text(verbatim: edited.shownName)
                    .font(.headline)
                    .foregroundStyle(edited.hasName ? .primary : .secondary)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .listRowBackground(Color.clear)
            // The fields under it already say it.
            .accessibilityHidden(true)
        }
    }

    private func nameSection(_ edited: EditedCategory) -> some View {
        Section {
            TextField(
                text: Binding(get: { edited.name }, set: model.changeName), prompt: Text(verbatim: edited.namePrompt)
            ) {
                Text(verbatim: "Nombre")
            }
            .focused($isNameFocused)
            .id(Self.nameSectionID)
        } header: {
            SectionHeader(title: "Nombre")
        } footer: {
            if let answer = answer(.underName) { AnswerLine(text: answer) }
        }
    }

    @ViewBuilder
    private func deletionSheet() -> some View {
        if let stored = model.edited?.stored {
            CategoryDeletionSheet(
                name: stored.name,
                movements: model.movements,
                answer: answer(.inDeletion),
                isDeleting: !model.acceptsTaps,
                onDelete: delete,
                onCancel: { isAskingToDelete = false }
            )
        }
    }

    private func answer(_ place: CategoryFormModel.Answer.Place) -> String? {
        model.answer.flatMap { $0.place == place ? $0.text : nil }
    }

    private func leave() {
        guard model.acceptsTaps else { return }
        if model.hasChanges {
            isAskingToLeave = true
        } else {
            dismiss()
        }
    }

    private func save() {
        let isNew = model.edited?.stored == nil
        Task {
            if isNew, let created = await model.create() {
                onCreated(created)
            } else if !isNew, await model.save() {
                onSaved()
            } else {
                readAnswer()
            }
        }
    }

    private func delete() {
        Task {
            if let deleted = await model.delete() {
                isAskingToDelete = false
                onDeleted(deleted)
            } else {
                readAnswer()
            }
        }
    }

    private func readAnswer() {
        guard let answer = model.answer else { return }
        AccessibilityNotification.Announcement(answer.text).post()
    }
}

#if DEBUG
import CoreTesting

private struct CategoryFormPreview: View {
    /// Nil for a new one.
    var category: CoreDomain.Category?
    var type = CategoryType.spend
    var name: String?
    var amount: Amount?
    var categories = PreviewCategories.repository()
    /// What the person does once the page is open.
    var act: (CategoryFormModel) async -> Void = { _ in }

    var body: some View {
        let model =
            if let category {
                CategoryFormModel(for: category.id, categories: categories)
            } else {
                CategoryFormModel(newOf: type, named: name, saving: amount, categories: categories)
            }
        NavigationStack {
            CategoryFormScreen(model: model, onCreated: { _ in }, onSaved: {}, onDeleted: { _ in })
        }
        .task {
            try? await Task.sleep(for: .milliseconds(300))
            await act(model)
        }
    }
}

#Preview("New Gasto") {
    CategoryFormPreview()
}

#Preview("New Ingreso") {
    CategoryFormPreview(type: .income)
}

#Preview("New, can be created") {
    CategoryFormPreview {
        $0.changeName(to: "Viajes")
        $0.pick(.teal)
    }
}

#Preview("From the search of the pad, with an Amount") {
    CategoryFormPreview(name: "Viajes", amount: try? Amount(cents: 1_800))
}

#Preview("From the search of the pad, largest text") {
    CategoryFormPreview(name: "Viajes", amount: try? Amount(cents: 1_800))
        .dynamicTypeSize(.accessibility5)
}

#Preview("Name taken") {
    CategoryFormPreview {
        $0.changeName(to: "comida")
        _ = await $0.create()
    }
}

#Preview("Not created") {
    CategoryFormPreview(categories: PreviewCategories.repository(writeFailure: .storageFailure)) {
        $0.changeName(to: "Viajes")
        _ = await $0.create()
    }
}

#Preview("Stored") {
    CategoryFormPreview(category: PreviewCategories.food)
}

#Preview("Stored, with no name") {
    CategoryFormPreview(category: PreviewCategories.food) { $0.changeName(to: "") }
}

#Preview("An icon that nobody knows") {
    CategoryFormPreview(
        category: PreviewCategories.unknownIcon,
        categories: PreviewCategories.repository([PreviewCategories.unknownIcon]))
}

#Preview("Saving") {
    CategoryFormPreview(
        category: PreviewCategories.food,
        categories: PreviewCategories.repository(writeGate: AsyncStream<Void>.makeStream().stream)
    ) {
        $0.pick(.red)
        _ = await $0.save()
    }
}

#Preview("Loading") {
    CategoryFormPreview(
        category: PreviewCategories.food, categories: PreviewCategories.repository(withholdsReads: true))
}

#Preview("Could not be read") {
    CategoryFormPreview(
        category: PreviewCategories.food, categories: PreviewCategories.repository(readFailure: .storageFailure))
}

#Preview("No longer there") {
    CategoryFormPreview(category: PreviewCategories.food, categories: PreviewCategories.repository([]))
}

#Preview("Very long name, largest text") {
    CategoryFormPreview(
        category: PreviewCategories.longName,
        categories: PreviewCategories.repository([PreviewCategories.longName])
    )
    .dynamicTypeSize(.accessibility5)
}
#endif
