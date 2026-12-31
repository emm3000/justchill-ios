import CoreDomain
import CoreUI
import SwiftUI

public struct EditMovementScreen<NewCategoryPage: View, AccountsPage: View>: View {
    private enum Sheet: Identifiable {
        case amount, category, account, day, note

        var id: Self { self }
    }

    private enum Page: Hashable {
        case newCategory(NewCategory)
        case accounts
    }

    @State private var model: EditMovementModel
    @State private var openSheet: Sheet?
    @State private var openPage: Page?
    // It waits for the sheet on screen to be gone, because the system opens nothing well while one closes.
    @State private var nextPage: Page?
    @State private var voice = AnswerVoice()
    @Environment(\.dismiss) private var dismiss

    private let newCategoryPage: (NewCategory, _ onCreated: @escaping (CoreDomain.Category) -> Void) -> NewCategoryPage
    private let accountsPage: (_ onAdded: @escaping (Account) -> Void) -> AccountsPage
    private let onSplit: (MovementID) -> Void
    private let onSaved: () -> Void
    private let onDeleted: (DeletedMovement, CoreDomain.Category?) -> Void

    public init(
        model: EditMovementModel,
        @ViewBuilder newCategoryPage:
            @escaping (NewCategory, _ onCreated: @escaping (CoreDomain.Category) -> Void) -> NewCategoryPage,
        @ViewBuilder accountsPage: @escaping (_ onAdded: @escaping (Account) -> Void) -> AccountsPage,
        onSplit: @escaping (MovementID) -> Void,
        onSaved: @escaping () -> Void,
        onDeleted: @escaping (DeletedMovement, CoreDomain.Category?) -> Void
    ) {
        _model = State(initialValue: model)
        self.newCategoryPage = newCategoryPage
        self.accountsPage = accountsPage
        self.onSplit = onSplit
        self.onSaved = onSaved
        self.onDeleted = onDeleted
    }

    public var body: some View {
        page
            .navigationTitle(Text(verbatim: model.edited?.movement.type.name ?? "Movimiento"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { deleteButton }
            // Before the pushed pages, which ask for themselves.
            .askingBeforeLeaving(
                hasChanges: model.hasChanges, acceptsTaps: model.acceptsTaps,
                lossWarning: model.edited?.movement.type.lossWarning ?? ""
            )
            .sheet(item: $openSheet, onDismiss: sheetClosed, content: sheet)
            .navigationDestination(item: $openPage) { page in
                pushed(page)
                    .onDisappear(perform: pageClosed)
            }
            .onChange(of: model.edited == nil) { _, isNotShown in
                guard isNotShown else { return }
                openSheet = nil
                nextPage = nil
                openPage = nil
            }
            .onChange(of: model.answer) { _, answer in
                if answer == .missingAccount || answer == .noAccounts { voice.say(answer?.text) }
            }
            .onAppear { model.dayChanged() }
            .task(id: model.readAttempt) { await model.observe() }
            .task {
                for await _ in NotificationCenter.default.messages(of: Calendar.self, for: .calendarDayChanged) {
                    model.dayChanged()
                }
            }
    }

    @ViewBuilder
    private var page: some View {
        switch model.phase {
        case .loading:
            WaitIndicator()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .loaded(let edited):
            details(of: edited)
                .disabled(!model.acceptsTaps)
        case .gone:
            GoneView(
                "Este movimiento ya no está", description: "Lo borraste, o trajiste una copia que no lo tenía.",
                onLeave: { dismiss() })
        case .failed:
            CouldNotReadView("No pudimos leer este movimiento", onRetry: model.readAgain)
        }
    }

    private func details(of edited: EditedMovement) -> some View {
        let categoryLook = CategoryLook(of: edited.category)
        return List {
            Section {
                AmountButton(money: edited.movement.money) { open(.amount) }
                    .listRowBackground(Color.clear)
            }
            Section {
                DetailRow(
                    label: edited.movement.type.categoryLabel,
                    value: edited.category.nameOrNone,
                    symbolName: categoryLook.symbolName,
                    symbolColor: categoryLook.color,
                    onTap: { open(.category) })
                DetailRow(
                    label: edited.movement.type.accountLabel,
                    value: edited.account?.name ?? "Sin cuenta",
                    symbolName: edited.account.map { AccountLook.symbolName(of: $0.type) },
                    onTap: { open(.account) })
                DetailRow(
                    label: "Cuándo",
                    value: DayText(Day(edited.movement.occurredAt), today: model.today).textInFull,
                    onTap: { open(.day) })
                DetailRow(
                    label: "Nota",
                    value: model.noteText.isEmpty ? "Sin nota" : model.noteText,
                    onTap: { open(.note) })
            }
            if let offer = model.splitOffer {
                SplitOfferSection(offer: offer, isEnabled: model.canSplit) { split(edited.movement) }
            }
        }
        .neutralTint()
        .safeAreaInset(edge: .bottom) {
            if model.hasChanges || model.answer != nil {
                SaveChangesBar(
                    answer: model.answer.map { PadLine($0.text, tone: $0.tone) },
                    hasChanges: model.hasChanges,
                    canSave: model.canSave,
                    onSave: save,
                    onForget: model.forgetChanges
                )
            }
        }
    }

    @ToolbarContentBuilder
    private var deleteButton: some ToolbarContent {
        if let type = model.edited?.movement.type {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Borrar", role: .destructive, action: delete)
                    .disabled(!model.acceptsTaps)
                    .accessibilityLabel(Text(verbatim: type.spokenDelete))
            }
        }
    }

    @ViewBuilder
    private func sheet(_ sheet: Sheet) -> some View {
        if let edited = model.edited {
            switch sheet {
            case .amount: AmountSheet(amount: edited.movement.amount, onChange: model.changeAmount)
            case .category:
                CategorySheet(
                    type: edited.movement.type,
                    pickedID: edited.category?.id,
                    groups: model.categoryGroups,
                    newName: model.newName,
                    onPick: model.pick,
                    onLeaveForNew: { close(then: .newCategory(model.newCategory(named: $0))) }
                )
            case .account:
                AccountSheet(
                    type: edited.movement.type,
                    accounts: model.allAccounts,
                    pickedID: edited.account?.id,
                    onPick: model.pick
                ) {
                    Section {
                        Button("Agregar otra cuenta") { close(then: .accounts) }
                    }
                }
            case .day:
                DaySheet(
                    today: model.today,
                    pickedDay: Day(edited.movement.occurredAt),
                    pickedDate: model.pickedDate,
                    latestDate: model.latestDate,
                    timeZone: model.timeZone,
                    onPick: model.pickDay
                )
            case .note: NoteSheet(model: model)
            }
        }
    }

    @ViewBuilder
    private func pushed(_ page: Page) -> some View {
        switch page {
        case .newCategory(let new):
            newCategoryPage(new) { created in
                model.pickCreated(created)
                openPage = nil
            }
        case .accounts:
            accountsPage { added in
                model.pickAdded(added)
                openPage = nil
            }
        }
    }

    private func open(_ sheet: Sheet) {
        model.readAgainIfOutdated()
        voice.cover()
        openSheet = sheet
    }

    private func close(then page: Page) {
        nextPage = page
        openSheet = nil
    }

    private func sheetClosed() {
        // A page that takes the place of the sheet covers this one just the same.
        guard let nextPage else { return voice.uncover(saying: model.answer?.text) }
        openPage = nextPage
        self.nextPage = nil
    }

    private func pageClosed() {
        // While it is covered nothing tells it that a new day started.
        model.dayChanged()
        voice.uncover(saying: model.answer?.text)
    }

    private func split(_ spend: Movement) {
        guard model.canSplit else { return }
        model.readAgainIfOutdated()
        onSplit(spend.id)
    }

    private func save() {
        Task {
            if await model.save() {
                onSaved()
            } else {
                voice.say(model.answer?.text)
            }
        }
    }

    private func delete() {
        Task {
            if let deleted = await model.delete() {
                onDeleted(deleted.movement, deleted.category)
            } else {
                voice.say(model.answer?.text)
            }
        }
    }
}

#if DEBUG
import CoreTesting

private struct EditMovementPreview: View {
    var movement = PreviewLedger.withIncome.first
    var isStored = true
    var accounts: any AccountRepository = InMemoryAccountRepository(accounts: [PreviewLedger.cashAccount])
    var act: (EditMovementModel) async -> Void = { _ in }

    var body: some View {
        if let movement {
            NavigationStack {
                let model = makeModel(movement)
                EditMovementScreen(
                    model: model,
                    newCategoryPage: { new, _ in Text(verbatim: new.name ?? "Categoría nueva") },
                    accountsPage: { _ in Text(verbatim: "Con qué pagas") },
                    onSplit: { _ in },
                    onSaved: {},
                    onDeleted: { _, _ in }
                )
                .task {
                    try? await Task.sleep(for: .milliseconds(300))
                    await act(model)
                }
            }
        }
    }

    private func makeModel(_ movement: Movement) -> EditMovementModel {
        EditMovementModel(
            movementID: movement.id,
            movements: InMemoryMovementRepository(
                movements: isStored ? [movement] : [], writeFailure: .storageFailure),
            accounts: accounts,
            categories: InMemoryCategoryRepository(
                categories: [PreviewLedger.food, PreviewLedger.salary],
                clock: FixedClock(now: PreviewLedger.december27Noon)),
            clock: FixedClock(now: PreviewLedger.december27Noon),
            timeZone: .gmt
        )
    }
}

#Preview("Spend") {
    EditMovementPreview()
}

#Preview("Income, no note") {
    EditMovementPreview(movement: PreviewLedger.withIncome.last)
}

#Preview("Changed to an Income") {
    EditMovementPreview { $0.pick(PreviewLedger.salary) }
}

#Preview("Not saved") {
    EditMovementPreview {
        $0.pick(PreviewLedger.salary)
        _ = await $0.save()
    }
}

#Preview("Changed, with its Account deleted") {
    let yape = Account(id: AccountID("yape"), name: "Yape", type: .wallet)
    EditMovementPreview(accounts: InMemoryAccountRepository(accounts: [yape])) {
        $0.pick(PreviewLedger.salary)
    }
}

#Preview("Loading") {
    EditMovementPreview(accounts: ScriptedAccountRepository(reads: []))
}

#Preview("Could not be read") {
    EditMovementPreview(accounts: FailingAccountRepository(failure: .storageFailure))
}

#Preview("No longer there") {
    EditMovementPreview(isStored: false)
}

#Preview("Changed, largest text") {
    EditMovementPreview { $0.pick(PreviewLedger.salary) }
        .dynamicTypeSize(.accessibility5)
}

#Preview("Long amount and note, largest text") {
    EditMovementPreview(movement: PreviewLedger.longAmounts.first)
        .dynamicTypeSize(.accessibility5)
}
#endif
