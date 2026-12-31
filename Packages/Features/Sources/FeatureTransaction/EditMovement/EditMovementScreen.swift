import CoreDomain
import CoreUI
import SwiftUI

/// The page of a Movement: seen whole, corrected or deleted. The page of a new Category and the one of the Accounts come
/// from `App`, because they belong to another feature.
public struct EditMovementScreen<NewCategoryPage: View, AccountsPage: View>: View {
    /// What can be open over the page. One at a time.
    private enum Sheet: Identifiable {
        case amount, category, account, day, note

        var id: Self { self }
    }

    /// What can be pushed over the page. One at a time.
    private enum Page: Hashable {
        case newCategory(NewCategory)
        case accounts
    }

    private static var shortestSwipeBack: CGFloat { 80 }

    @State private var model: EditMovementModel
    @State private var openSheet: Sheet?
    @State private var openPage: Page?
    /// It waits for the sheet on screen to be gone, because the system opens nothing well while one closes.
    @State private var nextPage: Page?
    /// From when a page starts to cover this one until it is gone.
    @State private var isUnderPage = false
    @State private var isAskingToLeave = false
    /// The page has to say that an Account is missing, once what is over it is gone.
    @State private var isAnswerUnread = false
    @Environment(\.dismiss) private var dismiss

    private let newCategoryPage: (NewCategory, @escaping (CoreDomain.Category) -> Void) -> NewCategoryPage
    private let accountsPage: (@escaping (Account) -> Void) -> AccountsPage
    private let onSaved: () -> Void
    private let onDeleted: (DeletedMovement, CoreDomain.Category?) -> Void

    /// Each builder gets what to call with what was created, as it was stored. This page closes what it opened.
    /// `onDeleted` gets the Movement as it was stored, and its Category if it is a live one.
    public init(
        model: EditMovementModel,
        @ViewBuilder newCategoryPage:
            @escaping (NewCategory, @escaping (CoreDomain.Category) -> Void) -> NewCategoryPage,
        @ViewBuilder accountsPage: @escaping (@escaping (Account) -> Void) -> AccountsPage,
        onSaved: @escaping () -> Void,
        onDeleted: @escaping (DeletedMovement, CoreDomain.Category?) -> Void
    ) {
        _model = State(initialValue: model)
        self.newCategoryPage = newCategoryPage
        self.accountsPage = accountsPage
        self.onSaved = onSaved
        self.onDeleted = onDeleted
    }

    public var body: some View {
        page
            .navigationTitle(Text(verbatim: model.edited?.movement.type.name ?? "Movimiento"))
            .navigationBarTitleDisplayMode(.inline)
            // `dismissalConfirmationDialog` asks before a window closes. No other modifier asks before a page is popped,
            // so while there is something to ask the page has its own way back.
            .navigationBarBackButtonHidden(holdsBack)
            .toolbar { barButtons }
            // Hiding the system's back button takes its swipe away too, and a swipe also has to ask.
            .simultaneousGesture(DragGesture().onEnded(leaveOnSwipe), isEnabled: holdsBack)
            .accessibilityAction(.escape, leave)
            .sheet(item: $openSheet, onDismiss: sheetClosed, content: sheet)
            .navigationDestination(item: $openPage) { page in
                pushed(page)
                    .onAppear { isUnderPage = true }
                    .onDisappear(perform: pageClosed)
            }
            .confirmationDialog(
                "¿Salir sin guardar?", isPresented: $isAskingToLeave, titleVisibility: .visible
            ) {
                Button("Salir sin guardar", role: .destructive) { dismiss() }
                Button("Seguir editando", role: .cancel) {}
            } message: {
                Text(verbatim: model.edited?.movement.type.lossWarning ?? "")
            }
            .onChange(of: model.edited == nil) { _, isNotShown in
                guard isNotShown else { return }
                openSheet = nil
                nextPage = nil
                openPage = nil
                isAskingToLeave = false
            }
            .onChange(of: model.answer) { _, answer in
                if answer == .missingAccount || answer == .noAccounts { readOnceUncovered() }
            }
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
            ContentUnavailableView {
                Label("Este movimiento ya no está", systemImage: "trash")
            } description: {
                Text(verbatim: "Lo borraste, o trajiste una copia que no lo tenía.")
            } actions: {
                Button("Volver") { dismiss() }
                    .buttonStyle(.bordered)
                    .controlSize(.large)
                    .neutralTint()
            }
        case .failed:
            CouldNotReadView("No pudimos leer este movimiento", onRetry: model.readAgain)
        }
    }

    private func details(of edited: EditedMovement) -> some View {
        List {
            Section {
                amountButton(edited.movement.money)
                    .listRowBackground(Color.clear)
            }
            Section {
                DetailRow(
                    label: edited.movement.type.categoryLabel,
                    value: edited.category.nameOrNone,
                    look: CategoryLook(of: edited.category),
                    onTap: { open(.category) })
                DetailRow(
                    label: edited.movement.type.accountLabel,
                    value: edited.account?.name ?? "Sin cuenta",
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
        }
        .neutralTint()
        .safeAreaInset(edge: .bottom) {
            if model.hasChanges || model.answer != nil {
                SaveChangesBar(
                    answer: model.answer,
                    hasChanges: model.hasChanges,
                    canSave: model.canSave,
                    onSave: save,
                    onForget: model.forgetChanges
                )
            }
        }
    }

    private func amountButton(_ money: MoneyText) -> some View {
        Button {
            open(.amount)
        } label: {
            Text(verbatim: money.text)
                .font(.largeTitle.bold())
                .monospacedDigit()
                .foregroundStyle(money.sign.tint)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .frame(maxWidth: .infinity)
        }
        .accessibilityLabel(Text(verbatim: money.spokenText))
        .accessibilityHint(Text(verbatim: "Cambiar el monto"))
    }

    @ToolbarContentBuilder
    private var barButtons: some ToolbarContent {
        if holdsBack {
            ToolbarItem(placement: .topBarLeading) {
                Button("Atrás", systemImage: "chevron.backward", action: leave)
                    .disabled(!model.acceptsTaps)
            }
        }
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
                    onNew: { close(then: .newCategory(model.newCategory(named: $0))) }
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

    /// The page cannot leave at once: it has changes to ask about, or it is saving or deleting.
    private var holdsBack: Bool {
        model.hasChanges || !model.acceptsTaps
    }

    private func open(_ sheet: Sheet) {
        model.readAgainIfOutdated()
        openSheet = sheet
    }

    private func close(then page: Page) {
        nextPage = page
        openSheet = nil
    }

    private func sheetClosed() {
        readUnreadAnswer()
        openPage = nextPage
        nextPage = nil
    }

    private func pageClosed() {
        isUnderPage = false
        // While it is covered nothing tells it that a new day started.
        model.dayChanged()
        readUnreadAnswer()
    }

    private func leave() {
        guard model.acceptsTaps else { return }
        if model.hasChanges {
            isAskingToLeave = true
        } else {
            dismiss()
        }
    }

    private func leaveOnSwipe(_ swipe: DragGesture.Value) {
        let isSideways = swipe.translation.width > 2 * abs(swipe.translation.height)
        guard swipe.translation.width > Self.shortestSwipeBack, isSideways else { return }
        leave()
    }

    private func save() {
        Task {
            if await model.save() {
                onSaved()
            } else {
                readAnswer()
            }
        }
    }

    private func delete() {
        Task {
            if let deleted = await model.delete() {
                onDeleted(deleted.movement, deleted.category)
            } else {
                readAnswer()
            }
        }
    }

    /// Closing a sheet or a page cuts off what VoiceOver is saying, so what one leaves behind is said after it.
    private func readOnceUncovered() {
        if openSheet == nil, !isUnderPage {
            readAnswer()
        } else {
            isAnswerUnread = true
        }
    }

    private func readUnreadAnswer() {
        guard isAnswerUnread else { return }
        isAnswerUnread = false
        readAnswer()
    }

    private func readAnswer() {
        guard let answer = model.answer else { return }
        AccessibilityNotification.Announcement(AnswerLine(answer: answer).text).post()
    }
}

#if DEBUG
import CoreTesting

private struct EditMovementPreview: View {
    var movement = PreviewLedger.withIncome.first
    var isStored = true
    var accounts: any AccountRepository = InMemoryAccountRepository(accounts: [PreviewLedger.cashAccount])
    /// What the person does once the page is read.
    var act: (EditMovementModel) async -> Void = { _ in }

    var body: some View {
        if let movement {
            NavigationStack {
                let model = makeModel(movement)
                EditMovementScreen(
                    model: model,
                    newCategoryPage: { new, _ in Text(verbatim: new.name ?? "Categoría nueva") },
                    accountsPage: { _ in Text(verbatim: "Con qué pagas") },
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
                categories: [PreviewLedger.food, PreviewLedger.salary], clock: FixedClock(now: PreviewLedger.noon)),
            clock: FixedClock(now: PreviewLedger.noon),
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
