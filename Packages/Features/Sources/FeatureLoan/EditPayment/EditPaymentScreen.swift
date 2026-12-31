import CoreDomain
import CoreUI
import SwiftUI

/// The page of a Payment: seen whole, corrected or deleted.
public struct EditPaymentScreen: View {
    /// What can be open over the page. One at a time.
    private enum Sheet: Identifiable {
        case amount, method, day, note

        var id: Self { self }
    }

    private static let couldNotRead = "No pudimos leer este pago"

    @State private var model: EditPaymentModel
    @State private var openSheet: Sheet?
    /// The page has something to say once the sheet over it is gone.
    @State private var isAnswerUnread = false
    @Environment(\.dismiss) private var dismiss

    private let onSaved: () -> Void
    private let onDeleted: (DeletedPayment, DeletedLoanText) -> Void

    /// Each closure has to close the page.
    public init(
        model: EditPaymentModel,
        onSaved: @escaping () -> Void,
        onDeleted: @escaping (DeletedPayment, DeletedLoanText) -> Void
    ) {
        _model = State(initialValue: model)
        self.onSaved = onSaved
        self.onDeleted = onDeleted
    }

    public var body: some View {
        page
            .navigationTitle(Text(verbatim: title))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { deleteButton }
            .askingBeforeLeaving(
                hasChanges: model.hasChanges, acceptsTaps: model.acceptsTaps,
                lossWarning: "Se pierde lo que cambiaste en este pago."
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

    private var title: String {
        model.edited.map { $0.direction.shortPaymentTitle(with: $0.person) } ?? "Pago"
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
                "Este pago ya no está", description: "Lo borraste, o trajiste una copia que no lo tenía.",
                onLeave: { dismiss() })
        case .failed:
            CouldNotReadView(Self.couldNotRead, onRetry: model.readAgain)
        }
    }

    private func details(of edited: EditedPayment) -> some View {
        EditList(
            answer: model.answer?.text(today: model.today),
            answersGiven: model.answersGiven,
            hasChanges: edited.hasChanges,
            canSave: model.canSave,
            onSave: save,
            onForget: model.forgetChanges
        ) {
            Section {
                AmountButton(money: MoneyText(edited.amount)) { open(.amount) }
                    .listRowBackground(Color.clear)
            }
            Section {
                LabeledContent {
                    Text(verbatim: edited.loan.loan.name.text(today: model.today))
                } label: {
                    Text(verbatim: "De qué deuda")
                }
                DetailRow(label: "Cómo", value: edited.method.name) { open(.method) }
                DetailRow(label: "Cuándo", value: DayText(edited.day, today: model.today).textInFull) { open(.day) }
                DetailRow(label: "Nota", value: edited.noteOrNone) { open(.note) }
            }
        }
    }

    @ToolbarContentBuilder
    private var deleteButton: some ToolbarContent {
        if model.edited != nil {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Borrar", role: .destructive, action: delete)
                    .disabled(!model.acceptsTaps)
                    .accessibilityLabel(Text(verbatim: "Borrar pago"))
            }
        }
    }

    @ViewBuilder
    private func sheet(_ sheet: Sheet) -> some View {
        if let edited = model.edited {
            switch sheet {
            case .amount: AmountSheet(amount: edited.amount, onChange: model.changeAmount)
            case .method: MethodSheet(pickedMethod: edited.method, onPick: model.pick)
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
        announce(answer.text(today: model.today))
    }

    private func announce(_ text: String) {
        AccessibilityNotification.Announcement(text).post()
    }
}

#if DEBUG
import CoreTesting

private struct EditPaymentPreview: View {
    var payment = PreviewLoans.ana.first?.payments.first
    var loans = PreviewLoans.repository(PreviewLoans.ana)
    /// What the person does once the page is read.
    var act: (EditPaymentModel) async -> Void = { _ in }

    @State private var model: EditPaymentModel?

    var body: some View {
        NavigationStack {
            if let model { EditPaymentScreen(model: model, onSaved: {}, onDeleted: { _, _ in }) }
        }
        .task {
            guard let payment else { return }
            let model = EditPaymentModel(
                paymentID: payment.id, loans: loans, clock: PreviewLoans.clock, timeZone: .gmt)
            self.model = model
            for await isRead in Observations({ model.edited != nil }) where isRead {
                await act(model)
                return
            }
        }
    }
}

#Preview("Lent") {
    EditPaymentPreview()
}

#Preview("Borrowed, of a debt with no note") {
    EditPaymentPreview(
        payment: PreviewLoans.juan.last?.payments.first, loans: PreviewLoans.repository(PreviewLoans.juan))
}

#Preview("Changed") {
    EditPaymentPreview { $0.pick(.transfer) }
}

#Preview("More than its debt can take") {
    EditPaymentPreview { $0.changeAmount(to: (try? Amount(cents: 18_001)) ?? .zero) }
}

#Preview("Not saved") {
    EditPaymentPreview(loans: PreviewLoans.repository(PreviewLoans.ana, writeFailure: .storageFailure)) {
        $0.pick(.transfer)
        _ = await $0.save()
    }
}

#Preview("It changed meanwhile") {
    EditPaymentPreview(loans: PreviewLoans.repository(PreviewLoans.ana, writeFailure: .changedSinceShown)) {
        $0.pick(.transfer)
        _ = await $0.save()
    }
}

#Preview("Not deleted") {
    EditPaymentPreview(loans: PreviewLoans.repository(PreviewLoans.ana, writeFailure: .storageFailure)) {
        _ = await $0.delete()
    }
}

#Preview("Saving") {
    EditPaymentPreview(loans: PreviewLoans.repository(PreviewLoans.ana, neverEndsWriting: true)) {
        $0.pick(.transfer)
        _ = await $0.save()
    }
}

#Preview("Loading") {
    EditPaymentPreview(loans: PreviewLoans.repository(withholdsLedger: true))
}

#Preview("Could not be read") {
    EditPaymentPreview(loans: PreviewLoans.repository(ledgerFailure: .storageFailure))
}

#Preview("No longer there") {
    EditPaymentPreview(loans: PreviewLoans.repository())
}

#Preview("Very long name") {
    EditPaymentPreview(
        payment: PreviewLoans.longNamePaid.first?.payments.first,
        loans: PreviewLoans.repository(PreviewLoans.longNamePaid))
}

#Preview("Largest text") {
    EditPaymentPreview { $0.changeAmount(to: (try? Amount(cents: 18_001)) ?? .zero) }
        .dynamicTypeSize(.accessibility5)
}
#endif
