import CoreDomain
import CoreUI
import SwiftUI

/// The pad of a Payment: an Amount for the Person, and the debts it goes to.
public struct NewPaymentScreen: View {
    /// What can be open over the pad. One at a time.
    private enum Sheet: Identifiable {
        case method, day, note

        var id: Self { self }
    }

    private static let couldNotRead = "No pudimos leer cuánto falta pagar"

    @State private var model: NewPaymentModel
    @State private var openSheet: Sheet?
    @State private var scrollPosition = ScrollPosition(edge: .top)
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.dismiss) private var dismiss

    private let onSaved: ([Payment]) -> Void

    /// `onSaved` gets a Payment for each debt that the save reached.
    public init(model: NewPaymentModel, onSaved: @escaping ([Payment]) -> Void) {
        _model = State(initialValue: model)
        self.onSaved = onSaved
    }

    public var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                if !scrollsWords { title }
                switch model.phase {
                case .reading: pad(of: nil)
                case .ready(let loans): pad(of: loans)
                case .failed: failure
                }
            }
            .padding([.horizontal, .bottom])
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { CloseButton { dismiss() } }
        }
        // Closed half way through a save, its failure would go unseen, and its success could close a later pad.
        .disabled(!model.acceptsTaps)
        .interactiveDismissDisabled(!model.acceptsTaps)
        .sheet(item: $openSheet, content: sheet)
        .onAppear(perform: readWhatWasUndone)
        .onChange(of: model.phase, readNewLoans)
        .onChange(of: model.failedReads) { announce(Self.couldNotRead) }
        .task(id: model.readAttempt) { await model.observe() }
        .task {
            for await _ in NotificationCenter.default.messages(of: Calendar.self, for: .calendarDayChanged) {
                model.dayChanged()
            }
        }
    }

    /// With large text the title and the answer would leave no room for the shortcuts, or be cut themselves.
    private var scrollsWords: Bool {
        dynamicTypeSize.isAccessibilitySize
    }

    /// Not in the bar, which would cut a long name.
    private var title: some View {
        Text(verbatim: model.direction.paymentTitle(with: model.person))
            .font(.headline)
            .multilineTextAlignment(.center)
            .accessibilityAddTraits(.isHeader)
    }

    @ViewBuilder
    private var failure: some View {
        let couldNotRead = CouldNotReadView(Self.couldNotRead, onRetry: model.readAgain)
        if scrollsWords {
            ScrollView {
                title
                couldNotRead
            }
        } else {
            couldNotRead
        }
    }

    @ViewBuilder
    private var answer: some View {
        if let answer = model.answer {
            PadLine(answer.text, tone: answer.tone)
        }
    }

    /// `loans` is nil while they are read, and when none is left.
    @ViewBuilder
    private func pad(of loans: PersonLoans?) -> some View {
        TypedAmountLine(typedAmount: model.typedAmount)
        ScrollView {
            VStack(spacing: 16) {
                if scrollsWords {
                    answer
                    title
                }
                if let answer = model.amountAnswer {
                    PadLine(answer.text(model.direction), tone: answer.tone)
                }
                if let loans {
                    PaymentShortcuts(loans: loans, onAll: fillWithEverything, onHalf: fillWithHalf)
                    destinations(among: loans)
                }
                details
            }
        }
        .scrollPosition($scrollPosition)
        .scrollBounceBehavior(.basedOnSize)
        AmountKeypad(onKey: press, onClear: clear)
        VStack(spacing: 8) {
            if !scrollsWords { answer }
            AccentButton("Guardar el pago", action: save)
                .disabled(!model.canSave)
        }
    }

    private var details: some View {
        PadDetailsRow(details: [
            .method(model.method) { openSheet = .method },
            .day(ShortDayText(model.day, today: model.today).text) { openSheet = .day },
            .note(model.noteText) { openSheet = .note },
        ])
    }

    @ViewBuilder
    private func destinations(among loans: PersonLoans) -> some View {
        let lines = loans.destinationLines(of: model.typedAmount.amount, today: model.today)
        if !lines.isEmpty {
            VStack(spacing: 4) {
                ForEach(lines.indices, id: \.self) { index in
                    Text(verbatim: lines[index])
                        .monospacedDigit()
                        .multilineTextAlignment(.center)
                }
            }
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .accessibilityElement(children: .combine)
        }
    }

    @ViewBuilder
    private func sheet(_ sheet: Sheet) -> some View {
        switch sheet {
        case .method: MethodSheet(pickedMethod: model.method, onPick: model.pick)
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
        }
    }

    private func press(_ key: AmountKeypadKey) {
        model.press(key)
        readAmount()
    }

    private func clear() {
        model.clear()
        readAmount()
    }

    private func fillWithEverything() {
        model.fillWithEverything()
        readAmount()
    }

    private func fillWithHalf() {
        model.fillWithHalf()
        readAmount()
    }

    private func save() {
        Task {
            if let payments = await model.save() {
                onSaved(payments)
            } else {
                readAnswer()
            }
        }
    }

    private func readAmount() {
        announce(model.typedAmount.spokenText, spokenAmountAnswer)
    }

    private func readAnswer() {
        // At the largest text sizes the line may be scrolled away.
        scrollPosition.scrollTo(edge: .top)
        announce(model.answer?.text, spokenAmountAnswer)
    }

    /// The debts also change when a save is refused for it, and both are said together then.
    private func readNewLoans() {
        if model.answer == .loansChanged {
            readAnswer()
        } else {
            announce(spokenAmountAnswer)
        }
    }

    /// Why the Amount cannot be saved. Nil when the line says anything else.
    private var spokenAmountAnswer: String? {
        guard let answer = model.amountAnswer, answer.isReadAloud else { return nil }
        return answer.text(model.direction)
    }

    private func readWhatWasUndone() {
        guard let answer = model.answer else { return }
        AccessibilityNotification.Announcement.postAsPadOpens(answer.text)
    }

    /// In one announcement, because a second one would cut the first off.
    private func announce(_ texts: String?...) {
        let said = texts.compactMap(\.self)
        guard !said.isEmpty else { return }
        AccessibilityNotification.Announcement(said.joined(separator: ". ")).post()
    }
}

#if DEBUG
import CoreTesting

private struct NewPaymentPreview: View {
    var loans = PreviewLoans.repository(PreviewLoans.ana)
    var name = "Ana Torres"
    var direction = LoanDirection.lent
    var digits: [Digit] = [.two, .zero, .zero]
    var undone: [Payment] = []
    /// Taps on "Guardar el pago" as soon as it can.
    var taps = false

    @State private var model: NewPaymentModel?

    var body: some View {
        Group {
            if let model { NewPaymentScreen(model: model, onSaved: { _ in }) }
        }
        .task {
            let model = NewPaymentModel(
                person: Person(name: name, key: PersonKey(name)), direction: direction, undone: undone, loans: loans,
                clock: PreviewLoans.clock, timeZone: .gmt)
            for digit in digits { model.press(.digit(digit)) }
            self.model = model
            guard taps else { return }
            for await canSave in Observations({ model.canSave }) where canSave {
                _ = await model.save()
                return
            }
        }
    }
}

#Preview("No Amount") {
    NewPaymentPreview(digits: [])
}

#Preview("To several debts") {
    NewPaymentPreview()
}

#Preview("To one debt, borrowed") {
    NewPaymentPreview(
        loans: PreviewLoans.repository(PreviewLoans.rosa), name: "Rosa", direction: .borrowed, digits: [.eight, .zero])
}

#Preview("More than what is left") {
    NewPaymentPreview(digits: [.nine, .nine, .nine])
}

#Preview("Nothing left to pay") {
    NewPaymentPreview(loans: PreviewLoans.repository(PreviewLoans.juan), name: "Juan", digits: [])
}

#Preview("Reading what is left") {
    NewPaymentPreview(loans: PreviewLoans.repository(withholdsLedger: true))
}

#Preview("Could not be read") {
    NewPaymentPreview(loans: PreviewLoans.repository(ledgerFailure: .storageFailure))
}

#Preview("Saving") {
    NewPaymentPreview(loans: PreviewLoans.repository(PreviewLoans.ana, neverEndsWriting: true), taps: true)
}

#Preview("The save failed") {
    NewPaymentPreview(loans: PreviewLoans.repository(PreviewLoans.ana, writeFailure: .storageFailure), taps: true)
}

#Preview("The debts changed") {
    NewPaymentPreview(loans: PreviewLoans.repository(PreviewLoans.ana, writeFailure: .changedSinceShown), taps: true)
}

#Preview("Brought back by \"Deshacer\"") {
    NewPaymentPreview(digits: [], undone: PreviewLoans.ana.flatMap(\.payments))
}

#Preview("Very long name") {
    NewPaymentPreview(loans: PreviewLoans.repository(PreviewLoans.longName), name: PreviewLoans.veryLongName)
}

#Preview("Largest text") {
    NewPaymentPreview()
        .dynamicTypeSize(.accessibility5)
}
#endif
