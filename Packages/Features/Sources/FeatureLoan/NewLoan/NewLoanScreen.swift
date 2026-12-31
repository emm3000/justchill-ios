import CoreDomain
import CoreUI
import SwiftUI

/// The pad of a new debt: an Amount, then a tap on a Person, which saves.
public struct NewLoanScreen: View {
    /// What can be open over the pad. One at a time.
    private enum Sheet: Identifiable {
        case day, note, interest, otherPerson

        var id: Self { self }
    }

    private static let couldNotRead = "No pudimos leer con quién tienes deudas"

    @State private var model: NewLoanModel
    @State private var openSheet: Sheet?
    @State private var scrollPosition = ScrollPosition(edge: .top)
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.dismiss) private var dismiss

    private let onSaved: (Loan) -> Void

    public init(model: NewLoanModel, onSaved: @escaping (Loan) -> Void) {
        _model = State(initialValue: model)
        self.onSaved = onSaved
    }

    public var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                TypedAmountLine(typedAmount: model.typedAmount)
                ScrollView {
                    VStack(spacing: 16) {
                        // With large text they would push the people, who save, out of sight.
                        if !dynamicTypeSize.isAccessibilitySize { details }
                        promptAndPeople
                        if dynamicTypeSize.isAccessibilitySize { details }
                    }
                }
                .scrollPosition($scrollPosition)
                .scrollBounceBehavior(.basedOnSize)
                AmountKeypad(onKey: press, onClear: clear)
            }
            .padding([.horizontal, .bottom])
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                CloseButton { dismiss() }
                ToolbarItem(placement: .principal) { directionPicker }
            }
        }
        // Closed half way through a save, its failure would go unseen, and its success could close a later pad.
        .disabled(!model.acceptsTaps)
        .interactiveDismissDisabled(!model.acceptsTaps)
        .sheet(item: $openSheet, content: sheet)
        .onChange(of: model.failedReads) { announce(Self.couldNotRead) }
        .task(id: model.readAttempt) { await model.observe() }
        .task {
            for await _ in NotificationCenter.default.messages(of: Calendar.self, for: .calendarDayChanged) {
                model.dayChanged()
            }
        }
    }

    private var directionPicker: some View {
        Picker("Quién prestó", selection: Binding(get: { model.direction }, set: model.change(to:))) {
            ForEach(LoanDirection.allCases, id: \.self) { direction in
                Text(verbatim: direction.padName).tag(direction)
            }
        }
        .pickerStyle(.segmented)
        .fixedSize()
    }

    private var details: some View {
        PadDetailsRow(details: [
            .day(ShortDayText(model.day, today: model.today).text) { openDetail(.day) },
            .note(model.noteText) { openDetail(.note) },
            .interest(model.typedInterest.interest) { openDetail(.interest) },
        ])
    }

    @ViewBuilder
    private var promptAndPeople: some View {
        switch model.phase {
        case .reading:
            EmptyView()
        case .ready(let people):
            prompt
            PeopleGrid(
                people: people,
                amount: model.typedAmount.amount,
                direction: model.direction,
                onTap: save,
                onOther: openOtherPerson
            )
        case .failed:
            prompt
            VStack(spacing: 8) {
                Text(verbatim: Self.couldNotRead)
                    .multilineTextAlignment(.center)
                RetryButton(onRetry: model.readAgain)
            }
            PeopleGrid(
                people: [],
                amount: model.typedAmount.amount,
                direction: model.direction,
                onTap: save,
                onOther: openOtherPerson
            )
        }
    }

    private var prompt: some View {
        PadLine(model.prompt.text(model.direction), tone: model.prompt.tone)
            .onAppear(perform: readWhatWasUndone)
    }

    @ViewBuilder
    private func sheet(_ sheet: Sheet) -> some View {
        switch sheet {
        case .day:
            DaySheet(
                today: model.today,
                pickedDay: model.day,
                pickedDate: model.day.noon(in: model.timeZone),
                latestDate: model.latestDate,
                timeZone: model.timeZone,
                onPick: model.pickDay
            )
        case .note: NoteSheet(model: model)
        case .interest: InterestSheet(model: model)
        case .otherPerson: OtherPersonSheet(model: model, onTap: save, onSaveTyped: saveWithTypedName)
        }
    }

    private func press(_ key: AmountKeypadKey) {
        model.press(key)
        announce(model.typedAmount.spokenText)
    }

    private func clear() {
        model.clear()
        announce(model.typedAmount.spokenText)
    }

    private func openDetail(_ sheet: Sheet) {
        model.openDetail()
        openSheet = sheet
    }

    private func openOtherPerson() {
        if model.openOtherPerson() {
            openSheet = .otherPerson
        } else {
            readAnswer()
        }
    }

    private func save(with person: Person) {
        Task { finish(await model.save(with: person)) }
    }

    private func saveWithTypedName() {
        Task { finish(await model.saveWithTypedName()) }
    }

    private func finish(_ loan: Loan?) {
        if let loan {
            onSaved(loan)
        } else if openSheet == .otherPerson {
            if let refusal = model.refusal { announce(refusal.text) }
        } else {
            readAnswer()
        }
    }

    private func readAnswer() {
        guard model.prompt.isAnswer else { return }
        // At the largest text sizes the line may be scrolled away.
        scrollPosition.scrollTo(edge: .top)
        announce(model.prompt.text(model.direction))
    }

    private func readWhatWasUndone() {
        guard model.prompt == .askPersonAgain else { return }
        AccessibilityNotification.Announcement.postAsPadOpens(model.prompt.text(model.direction))
    }

    private func announce(_ text: String) {
        AccessibilityNotification.Announcement(text).post()
    }
}

#if DEBUG
import CoreTesting

private struct NewLoanPreview: View {
    var loans = PreviewLoans.repository(PreviewLoans.everybody)
    var direction = LoanDirection.lent
    var digits: [Digit] = [.five, .zero]
    var undone: Loan?
    /// Taps on Ana as soon as it opens.
    var taps = false

    @State private var model: NewLoanModel?

    var body: some View {
        Group {
            if let model { NewLoanScreen(model: model, onSaved: { _ in }) }
        }
        .task {
            let model = NewLoanModel(undone: undone, loans: loans, clock: PreviewLoans.clock, timeZone: .gmt)
            if undone == nil { model.change(to: direction) }
            for digit in digits { model.press(.digit(digit)) }
            self.model = model
            if taps { _ = await model.save(with: Person(name: "Ana Torres", key: PersonKey("Ana Torres"))) }
        }
    }
}

#Preview("No Amount") {
    NewLoanPreview(digits: [])
}

#Preview("Lent") {
    NewLoanPreview()
}

#Preview("Borrowed") {
    NewLoanPreview(direction: .borrowed)
}

#Preview("Nobody known yet") {
    NewLoanPreview(loans: PreviewLoans.repository())
}

#Preview("A tap with no Amount") {
    NewLoanPreview(digits: [], taps: true)
}

#Preview("The save failed") {
    NewLoanPreview(loans: PreviewLoans.repository(PreviewLoans.everybody, writeFailure: .storageFailure), taps: true)
}

#Preview("Saving") {
    NewLoanPreview(loans: PreviewLoans.repository(PreviewLoans.everybody, neverEndsWriting: true), taps: true)
}

#Preview("Reading the people") {
    NewLoanPreview(loans: PreviewLoans.repository(withholdsLedger: true))
}

#Preview("The people could not be read") {
    NewLoanPreview(loans: PreviewLoans.repository(ledgerFailure: .storageFailure))
}

#Preview("Brought back by \"Deshacer\"") {
    NewLoanPreview(digits: [], undone: PreviewLoans.ana.first?.loan)
}

#Preview("Very long name") {
    NewLoanPreview(loans: PreviewLoans.repository(PreviewLoans.longName + PreviewLoans.ana))
}

#Preview("Largest text") {
    NewLoanPreview()
        .dynamicTypeSize(.accessibility5)
}
#endif
