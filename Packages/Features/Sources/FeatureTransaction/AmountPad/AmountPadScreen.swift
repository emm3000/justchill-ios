import CoreDomain
import CoreUI
import SwiftUI

/// Anotar: an Amount, then a tap on its Category, which saves.
public struct AmountPadScreen: View {
    /// What can be open over the pad. One at a time.
    private enum Sheet: Identifiable {
        case more, account, day, note

        var id: Self { self }
    }

    @State private var model: AmountPadModel
    @State private var readAttempt = 0
    @State private var scrollPosition = ScrollPosition(edge: .top)
    @State private var openSheet: Sheet?
    /// A tap in "Más" saved nothing, and the pad still has to say why.
    @State private var isAnswerUnread = false
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.dismiss) private var dismiss

    private let onSaved: (Movement, CoreDomain.Category?) -> Void

    public init(model: AmountPadModel, onSaved: @escaping (Movement, CoreDomain.Category?) -> Void) {
        _model = State(initialValue: model)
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
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cerrar", systemImage: "xmark", role: .close) { dismiss() }
                }
                ToolbarItem(placement: .principal) { typePicker }
            }
        }
        .sheet(item: $openSheet, onDismiss: readUnreadAnswer, content: sheet)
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
                CategoryGrid(
                    categories: categories,
                    amount: model.typedAmount.amount,
                    onTap: save,
                    onMore: { openSheet = .more }
                )
                if dynamicTypeSize.isAccessibilitySize { details }
            }
        case .failed:
            ContentUnavailableView {
                Label("No pudimos leer tus cuentas y categorías", systemImage: "exclamationmark.triangle")
            } description: {
                Text(verbatim: "Prueba otra vez. Si sigue igual, cierra la app y vuelve a abrirla.")
            } actions: {
                Button("Reintentar") { readAttempt += 1 }
                    .buttonStyle(.bordered)
                    .controlSize(.large)
                    .tint(.primary)
            }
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
            AccountSheet(type: model.type, accounts: model.allAccounts, pickedID: model.account?.id, onPick: model.pick)
        case .day:
            DaySheet(
                today: model.today,
                yesterday: model.yesterday,
                pickedDay: model.day,
                pickedDate: model.dayAsDate,
                latestDate: model.latestDate,
                zone: model.zone,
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
            onTap: save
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

    private func announce(_ text: String) {
        AccessibilityNotification.Announcement(text).post()
    }
}

#if DEBUG
import CoreTesting

private struct AmountPadPreview: View {
    var type = MovementType.spend
    var digits: [Digit] = []
    var accounts: any AccountRepository = InMemoryAccountRepository(accounts: [
        Account(id: AccountID("cash"), name: "Efectivo", type: .cash)
    ])

    var body: some View {
        AmountPadScreen(model: makeModel(), onSaved: { _, _ in })
    }

    private func makeModel() -> AmountPadModel {
        let model = AmountPadModel(
            accounts: accounts,
            categories: InMemoryCategoryRepository(categories: [
                makeCategory("Comida", .spend, iconID: "food", colorID: "orange"),
                makeCategory("Transporte", .spend, iconID: "car", colorID: "blue"),
                makeCategory("Mercado", .spend, iconID: "groceries", colorID: "green"),
                makeCategory("Salidas", .spend, iconID: "party", colorID: "pink"),
                makeCategory("Casa", .spend, iconID: "home", colorID: "purple"),
                makeCategory("Sueldo", .income, iconID: "salary", colorID: "green"),
                makeCategory("Ventas", .income, iconID: "shopping", colorID: "blue"),
            ]),
            movements: InMemoryMovementRepository(),
            unsavedStore: UnsavedMovementStore(file: .temporaryDirectory.appending(path: UUID().uuidString)),
            clock: FixedClock(now: Date(timeIntervalSince1970: 1_797_350_400)),
            zone: .gmt
        )
        model.change(to: type)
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

#Preview("Largest text") {
    AmountPadPreview(digits: [.one, .eight])
        .dynamicTypeSize(.accessibility5)
}
#endif
