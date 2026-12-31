import CoreDomain
import CoreUI
import SwiftUI

/// The page of a debt: seen whole, corrected or deleted.
public struct EditLoanScreen: View {
    /// What can be open over the page. One at a time.
    private enum Sheet: Identifiable {
        case amount, person, day, note, interest

        var id: Self { self }
    }

    private static let couldNotRead = "No pudimos leer esta deuda"

    @State private var model: EditLoanModel
    @State private var openSheet: Sheet?
    /// The page has something to say once the sheet over it is gone.
    @State private var isAnswerUnread = false
    @Environment(\.dismiss) private var dismiss

    private let onSaved: () -> Void
    private let onDeleted: (DeletedLoan, DeletedLoanText) -> Void

    /// Each closure has to close the page.
    public init(
        model: EditLoanModel,
        onSaved: @escaping () -> Void,
        onDeleted: @escaping (DeletedLoan, DeletedLoanText) -> Void
    ) {
        _model = State(initialValue: model)
        self.onSaved = onSaved
        self.onDeleted = onDeleted
    }

    public var body: some View {
        page
            .navigationTitle(Text(verbatim: "Deuda"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { deleteButton }
            .askingBeforeLeaving(
                hasChanges: model.hasChanges, acceptsTaps: model.acceptsTaps,
                lossWarning: "Se pierde lo que cambiaste en esta deuda."
            )
            .sheet(item: $openSheet, onDismiss: readUnreadAnswer, content: sheet)
            .onChange(of: model.edited == nil) { _, isNotShown in
                if isNotShown { openSheet = nil }
            }
            .onChange(of: model.answersGiven, readOnceUncovered)
            .onChange(of: model.failedReads) { announce(Self.couldNotRead) }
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
                "Esta deuda ya no está", description: "La borraste, o trajiste una copia que no la tenía.",
                onLeave: { dismiss() })
        case .failed:
            CouldNotReadView(Self.couldNotRead, onRetry: model.readAgain)
        }
    }

    private func details(of edited: EditedLoan) -> some View {
        EditList(
            answer: model.answer?.text,
            answersGiven: model.answersGiven,
            hasChanges: edited.hasChanges,
            canSave: model.canSave,
            onSave: save,
            onForget: model.forgetChanges
        ) {
            Section {
                AmountButton(money: MoneyText(edited.principal)) { open(.amount) }
                    .listRowBackground(Color.clear)
            }
            Section {
                DetailRow(label: edited.direction.whoLabel, value: edited.person.name) { open(.person) }
                DetailRow(label: "Cuándo", value: DayText(edited.day, today: model.today).textInFull) { open(.day) }
                DetailRow(label: "Nota", value: edited.noteOrNone) { open(.note) }
                DetailRow(label: "Interés", value: edited.interest.textOrNone) { open(.interest) }
            }
        }
    }

    @ToolbarContentBuilder
    private var deleteButton: some ToolbarContent {
        if model.edited != nil {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Borrar", role: .destructive, action: delete)
                    .disabled(!model.acceptsTaps)
                    .accessibilityLabel(Text(verbatim: "Borrar deuda"))
            }
        }
    }

    @ViewBuilder
    private func sheet(_ sheet: Sheet) -> some View {
        if let edited = model.edited {
            switch sheet {
            case .amount: AmountSheet(amount: edited.principal, onChange: model.changePrincipal)
            case .person:
                PersonSheet(
                    direction: edited.direction,
                    paid: edited.stored.paid,
                    pickedPerson: edited.person,
                    people: model.people,
                    onPick: model.pick,
                    onPickTyped: model.pick(typed:)
                )
            case .day:
                DaySheet(
                    today: model.today,
                    pickedDay: edited.day,
                    pickedDate: model.pickedDate,
                    latestDate: model.latestDate,
                    timeZone: model.timeZone,
                    onPick: model.pickDay
                )
            case .note: NoteSheet(model: model)
            case .interest: InterestSheet(model: model)
            }
        }
    }

    private func open(_ sheet: Sheet) {
        model.readAgainIfOutdated()
        openSheet = sheet
    }

    private func save() {
        Task {
            if await model.save() { onSaved() }
        }
    }

    private func delete() {
        Task {
            guard let deleted = await model.delete() else { return }
            onDeleted(deleted, DeletedLoanText(deleted, today: model.today))
        }
    }

    /// Closing a sheet cuts off what VoiceOver is saying, so what one leaves behind is said after it.
    private func readOnceUncovered() {
        if openSheet == nil {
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
        announce(answer.text)
    }

    private func announce(_ text: String) {
        AccessibilityNotification.Announcement(text).post()
    }
}

#if DEBUG
import CoreTesting

private struct EditLoanPreview: View {
    var loan = PreviewLoans.ana.first
    var loans = PreviewLoans.repository(PreviewLoans.everybody)
    /// What the person does once the page is read.
    var act: (EditLoanModel) async -> Void = { _ in }

    @State private var model: EditLoanModel?

    var body: some View {
        NavigationStack {
            if let model { EditLoanScreen(model: model, onSaved: {}, onDeleted: { _, _ in }) }
        }
        .task {
            guard let loan else { return }
            let model = EditLoanModel(loanID: loan.loan.id, loans: loans, clock: PreviewLoans.clock, timeZone: .gmt)
            self.model = model
            for await isRead in Observations({ model.edited != nil }) where isRead {
                await act(model)
                return
            }
        }
    }
}

#Preview("Lent") {
    EditLoanPreview()
}

#Preview("Borrowed, with no note") {
    EditLoanPreview(loan: PreviewLoans.rosa.first)
}

#Preview("Changed") {
    EditLoanPreview { $0.changeInterest(to: "7.5") }
}

#Preview("Less than what was paid") {
    EditLoanPreview { $0.changePrincipal(to: (try? Amount(cents: 5_499)) ?? .zero) }
}

#Preview("Not saved") {
    EditLoanPreview(loans: PreviewLoans.repository(PreviewLoans.ana, writeFailure: .storageFailure)) {
        $0.changeInterest(to: "7.5")
        _ = await $0.save()
    }
}

#Preview("It changed meanwhile") {
    EditLoanPreview(loans: PreviewLoans.repository(PreviewLoans.ana, writeFailure: .changedSinceShown)) {
        $0.changeInterest(to: "7.5")
        _ = await $0.save()
    }
}

#Preview("Not deleted") {
    EditLoanPreview(loans: PreviewLoans.repository(PreviewLoans.ana, writeFailure: .storageFailure)) {
        _ = await $0.delete()
    }
}

#Preview("Saving") {
    EditLoanPreview(loans: PreviewLoans.repository(PreviewLoans.ana, neverEndsWriting: true)) {
        $0.changeInterest(to: "7.5")
        _ = await $0.save()
    }
}

#Preview("Loading") {
    EditLoanPreview(loans: PreviewLoans.repository(withholdsLedger: true))
}

#Preview("Could not be read") {
    EditLoanPreview(loans: PreviewLoans.repository(ledgerFailure: .storageFailure))
}

#Preview("No longer there") {
    EditLoanPreview(loans: PreviewLoans.repository())
}

#Preview("Very long name") {
    EditLoanPreview(loan: PreviewLoans.longName.first, loans: PreviewLoans.repository(PreviewLoans.longName))
}

#Preview("Largest text") {
    EditLoanPreview { $0.changePrincipal(to: (try? Amount(cents: 5_499)) ?? .zero) }
        .dynamicTypeSize(.accessibility5)
}
#endif
