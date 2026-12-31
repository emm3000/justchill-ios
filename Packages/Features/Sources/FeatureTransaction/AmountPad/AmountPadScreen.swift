import CoreDomain
import CoreUI
import SwiftUI

/// Anotar: an Amount, then a tap on its Category, which saves. The page of a new Category and the form of a new Account
/// come from `App`, because they belong to another feature.
public struct AmountPadScreen<NewCategoryPage: View, NewAccountForm: View>: View {
    /// What can be open over the pad. One at a time.
    private enum Sheet: Identifiable {
        case more, account, newAccount, day, note

        var id: Self { self }
    }

    /// What waits for the sheet on screen to be gone, because the system opens nothing well while one closes.
    private enum Next {
        case newCategory(NewCategory)
        case newAccount
    }

    @State private var model: AmountPadModel
    @State private var readAttempt = 0
    @State private var scrollPosition = ScrollPosition(edge: .top)
    @State private var openSheet: Sheet?
    @State private var next: Next?
    /// The page over the pad, when it is open.
    @State private var newCategory: NewCategory?
    /// A tap in "Más", or on the page of a new Category, saved nothing, and the pad still has to say why.
    @State private var isAnswerUnread = false
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.dismiss) private var dismiss

    private let newCategoryPage: (NewCategory, @escaping (CoreDomain.Category) -> Void) -> NewCategoryPage
    private let newAccountForm: (@escaping (Account) -> Void) -> NewAccountForm
    private let onSaved: (Movement, CoreDomain.Category?) -> Void

    /// Each builder gets what to call with what was created, as it was stored. The pad closes what it opened.
    public init(
        model: AmountPadModel,
        @ViewBuilder newCategoryPage:
            @escaping (NewCategory, @escaping (CoreDomain.Category) -> Void) -> NewCategoryPage,
        @ViewBuilder newAccountForm: @escaping (@escaping (Account) -> Void) -> NewAccountForm,
        onSaved: @escaping (Movement, CoreDomain.Category?) -> Void
    ) {
        _model = State(initialValue: model)
        self.newCategoryPage = newCategoryPage
        self.newAccountForm = newAccountForm
        self.onSaved = onSaved
    }

    public var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                TypedAmountLine(typedAmount: model.typedAmount)
                ScrollView { promptAndCategories }
                    .scrollPosition($scrollPosition)
                    .scrollBounceBehavior(.basedOnSize)
                AmountKeypad(onKey: press, onClear: clear)
            }
            .disabled(!model.acceptsTaps)
            .padding([.horizontal, .bottom])
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                CloseButton { dismiss() }
                ToolbarItem(placement: .principal) { typePicker }
            }
            .navigationDestination(item: $newCategory) { newCategory in
                newCategoryPage(newCategory, save(inCreated:))
                    // A swipe down would close the whole pad.
                    .interactiveDismissDisabled()
                    .onDisappear(perform: readUnreadAnswer)
            }
        }
        .sheet(item: $openSheet, onDismiss: sheetClosed, content: sheet)
        .onAppear(perform: model.keep)
        // Reached by "Cerrar" and by a swipe down alike.
        .onDisappear(perform: model.close)
        .task(id: readAttempt) { await model.observe() }
        .task {
            for await _ in NotificationCenter.default.messages(of: Calendar.self, for: .calendarDayChanged) {
                model.dayChanged()
            }
        }
    }

    private var typePicker: some View {
        Picker("Tipo", selection: Binding(get: { model.type }, set: model.change(to:))) {
            Text(verbatim: "Gasto").tag(MovementType.spend)
            Text(verbatim: "Ingreso").tag(MovementType.income)
        }
        .pickerStyle(.segmented)
        .fixedSize()
        .disabled(!model.acceptsTaps)
    }

    @ViewBuilder
    private var promptAndCategories: some View {
        switch model.phase {
        case .reading:
            EmptyView()
        case .ready(let categories):
            VStack(spacing: 16) {
                // With large text they would push the Categories, which save, out of sight.
                if !dynamicTypeSize.isAccessibilitySize { details }
                PromptLine(prompt: model.prompt, type: model.type)
                    .onAppear(perform: readWhatWasUndone)
                CategoryGrid(
                    categories: categories,
                    amount: model.typedAmount.amount,
                    onTap: save,
                    onMore: { openSheet = .more }
                )
                if dynamicTypeSize.isAccessibilitySize { details }
            }
        case .failed:
            CouldNotReadView("No pudimos leer tus cuentas y categorías") { readAttempt += 1 }
        }
    }

    private var details: some View {
        PadDetails(
            accountName: model.account?.name,
            dayText: ShortDayText(model.day, today: model.today).text,
            note: model.noteText,
            onAccount: { openSheet = .account },
            onDay: { openSheet = .day },
            onNote: { openSheet = .note }
        )
    }

    @ViewBuilder
    private func sheet(_ sheet: Sheet) -> some View {
        switch sheet {
        case .more: moreCategories
        case .account:
            AccountSheet(
                type: model.type, accounts: model.allAccounts, pickedID: model.account?.id, onPick: model.pick
            ) {
                SuggestionsSection(
                    suggestions: model.suggestions,
                    hasAddFailed: model.hasAddFailed,
                    onAdd: add,
                    onAddOther: { close(then: .newAccount) }
                )
            }
        case .newAccount:
            newAccountForm { added in
                model.pickAdded(added)
                openSheet = nil
            }
        case .day:
            DaySheet(
                today: model.today,
                pickedDay: model.day,
                pickedDate: model.dayAsDate,
                latestDate: model.latestDate,
                timeZone: model.timeZone,
                onPick: model.pickDay
            )
        case .note: NoteSheet(model: model)
        }
    }

    private var moreCategories: some View {
        MoreCategoriesSheet(
            type: model.type,
            amount: model.typedAmount.amount,
            categories: model.allCategories,
            newName: model.newName,
            onTap: save,
            onNew: { close(then: .newCategory(model.newCategory(named: $0))) }
        )
        .disabled(!model.acceptsTaps)
    }

    private func press(_ key: AmountKeypadKey) {
        switch key {
        case .digit(let digit): model.enter(digit)
        case .decimalPoint: model.enterDecimalPoint()
        case .delete: model.deleteLast()
        }
        announce(model.typedAmount.spokenText)
    }

    private func clear() {
        model.clear()
        announce(model.typedAmount.spokenText)
    }

    private func save(in category: CoreDomain.Category?) {
        Task {
            if let movement = await model.save(in: category?.id) {
                onSaved(movement, category)
            } else if openSheet == .more {
                // Said once "Más" is gone, because closing it cuts off what VoiceOver is saying.
                isAnswerUnread = true
                openSheet = nil
            } else {
                readAnswer()
            }
        }
    }

    /// The page stays until the Movement is saved, which closes the whole pad, or is not, and the pad says why.
    private func save(inCreated category: CoreDomain.Category) {
        Task {
            if let movement = await model.save(inCreated: category) {
                onSaved(movement, category)
            } else {
                isAnswerUnread = true
                newCategory = nil
            }
        }
    }

    private func add(_ suggestion: SuggestedAccount) {
        Task {
            switch await model.add(suggestion) {
            case .added:
                if openSheet == .account { openSheet = nil }
            case .failed:
                announce(SuggestionsSection.failure)
            case .alreadyThere, .cancelled, nil:
                break
            }
        }
    }

    private func close(then next: Next) {
        self.next = next
        openSheet = nil
    }

    private func sheetClosed() {
        model.accountChoiceClosed()
        readUnreadAnswer()
        switch next {
        case .newCategory(let new): newCategory = new
        case .newAccount: openSheet = .newAccount
        case nil: break
        }
        next = nil
    }

    private func readUnreadAnswer() {
        guard isAnswerUnread else { return }
        isAnswerUnread = false
        readAnswer()
    }

    private func readAnswer() {
        let line = PromptLine(prompt: model.prompt, type: model.type)
        guard line.isAnswer else { return }
        // At the largest text sizes the line may be scrolled away.
        scrollPosition.scrollTo(edge: .top)
        announce(line.text)
    }

    private func readWhatWasUndone() {
        guard model.prompt == .askCategoryAgain else { return }
        AccessibilityNotification.Announcement.postAsPadOpens(PromptLine(prompt: model.prompt, type: model.type).text)
    }

    private func announce(_ text: String) {
        AccessibilityNotification.Announcement(text).post()
    }
}

#if DEBUG
import CoreTesting

private struct AmountPadPreview: View {
    var type = MovementType.spend
    var digits: [Digit] = []
    var undone: Movement?
    var accounts: any AccountRepository = InMemoryAccountRepository(accounts: [
        Account(id: AccountID("cash"), name: "Efectivo", type: .cash)
    ])

    var body: some View {
        AmountPadScreen(
            model: makeModel(),
            newCategoryPage: { new, _ in Text(verbatim: new.name ?? "Categoría nueva") },
            newAccountForm: { _ in Text(verbatim: "¿Con qué más pagas?") },
            onSaved: { _, _ in }
        )
    }

    private func makeModel() -> AmountPadModel {
        let store = UnsavedMovementStore(file: .temporaryDirectory.appending(path: UUID().uuidString))
        let model = AmountPadModel(
            undone: undone,
            accounts: accounts,
            categories: InMemoryCategoryRepository(
                categories: [
                    makeCategory("Comida", .spend, iconID: "food", colorID: "orange"),
                    makeCategory("Transporte", .spend, iconID: "car", colorID: "blue"),
                    makeCategory("Mercado", .spend, iconID: "groceries", colorID: "green"),
                    makeCategory("Salidas", .spend, iconID: "party", colorID: "pink"),
                    makeCategory("Casa", .spend, iconID: "home", colorID: "purple"),
                    makeCategory("Sueldo", .income, iconID: "salary", colorID: "green"),
                    makeCategory("Ventas", .income, iconID: "shopping", colorID: "blue"),
                ], clock: FixedClock(now: Date(timeIntervalSince1970: 1_797_350_400))),
            movements: InMemoryMovementRepository(),
            unsavedStore: store,
            clock: FixedClock(now: Date(timeIntervalSince1970: 1_797_350_400)),
            timeZone: .gmt
        )
        if undone == nil { model.change(to: type) }
        digits.forEach(model.enter)
        return model
    }

    private func makeCategory(
        _ name: String, _ type: CategoryType, iconID: String, colorID: String
    ) -> CoreDomain.Category {
        CoreDomain.Category(
            id: CategoryID(name), name: name, iconID: iconID, colorID: colorID, type: type,
            createdAt: Date(timeIntervalSince1970: 0))
    }
}

#Preview("Empty") {
    AmountPadPreview()
}

#Preview("Spend") {
    AmountPadPreview(digits: [.one, .eight])
}

#Preview("Income") {
    AmountPadPreview(type: .income, digits: [.three, .five, .zero, .zero])
}

#Preview("Could not be read") {
    AmountPadPreview(digits: [.one, .eight], accounts: FailingAccountRepository(failure: .storageFailure))
}

#Preview("No Account") {
    AmountPadPreview(digits: [.one, .eight], accounts: InMemoryAccountRepository(accounts: []))
}

#Preview("Brought back by \"Deshacer\"") {
    AmountPadPreview(undone: PreviewLedger.onlyMonthBefore.first)
}

#Preview("Largest text") {
    AmountPadPreview(digits: [.one, .eight])
        .dynamicTypeSize(.accessibility5)
}
#endif
