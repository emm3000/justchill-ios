import CoreDomain
import CoreUI
import Foundation
import Observation

/// Types what a Person paid, or was paid, and saves it on the debts it reaches.
/// `docs/product/debts.md`, "The pad of a Payment".
@Observable
public final class NewPaymentModel: NoteEditing {
    enum Phase: Equatable {
        case reading
        /// Nil when no debt is left with this Person in this direction.
        case ready(PersonLoans?)
        case failed
    }

    /// The line beside the button.
    enum Answer: CaseIterable {
        case saveFailed
        case loansChanged
        /// On the pad that "Deshacer" brought back.
        case notSavedAnymore
    }

    /// What came of the last try to save. The debts it was saved to stay on screen until the pad closes.
    private enum LastTry: Equatable {
        case none
        case saving(to: PersonLoans)
        case saveFailed
        case loansChanged
        case saved(to: PersonLoans)
    }

    let direction: LoanDirection
    /// With the name as it is shown now: another debt can bring another spelling.
    private(set) var person: Person
    private(set) var typedAmount: TypedAmount
    private(set) var method: PaymentMethod
    private(set) var today: Day
    /// When it changes, the screen starts `observe()` again.
    private(set) var readAttempt = 1
    /// How many failed reads the person was told of. It tells one from an equal one before it.
    private(set) var failedReads = 0

    private var typedNote: TypedNote
    /// Nil until a day is picked, so an untouched one is the day of the tap that saves.
    private var pickedDay: Day?
    private var lastRead = Phase.reading
    private var lastTry = LastTry.none

    /// The hour that the pad keeps when "Deshacer" brought it back.
    private let undonePaidAt: OccurredAt?
    private let loans: any LoanRepository
    private let clock: any WallClock
    let timeZone: TimeZone

    /// Starts with `undone`, the Payments of one save that "Deshacer" took back, as the one Amount that was typed.
    public init(
        person: Person,
        direction: LoanDirection,
        undone: [Payment] = [],
        loans: any LoanRepository,
        clock: any WallClock,
        timeZone: TimeZone
    ) {
        self.person = person
        self.direction = direction
        typedAmount = undone.isEmpty ? TypedAmount() : TypedAmount(undone.total)
        // They are all alike but for the debt and its part of the Amount.
        method = undone.first?.method ?? .cash
        typedNote = TypedNote(undone.first?.note ?? "")
        undonePaidAt = undone.first?.paidAt
        pickedDay = undone.first.map { Day($0.paidAt) }
        self.loans = loans
        self.clock = clock
        self.timeZone = timeZone
        today = Day(clock.now, in: timeZone)
    }

    var phase: Phase {
        switch lastTry {
        case .none, .saveFailed, .loansChanged: lastRead
        case .saving(let loans), .saved(let loans): .ready(loans)
        }
    }

    /// The debts on the pad. Nil while there are none.
    var shownLoans: PersonLoans? {
        guard case .ready(let loans) = phase else { return nil }
        return loans
    }

    /// The line under the Amount. Nil until what is left is read.
    var amountAnswer: PaymentAnswer? {
        guard case .ready(let loans) = phase else { return nil }
        return loans?.answer(to: typedAmount.amount) ?? .nothingLeft
    }

    var answer: Answer? {
        switch lastTry {
        case .saveFailed: .saveFailed
        case .loansChanged: .loansChanged
        case .none, .saving, .saved: undonePaidAt == nil ? nil : .notSavedAnymore
        }
    }

    var canSave: Bool {
        acceptsTaps && loansToPay != nil
    }

    /// One save per pad: false while it runs, and after it until the pad is gone.
    var acceptsTaps: Bool {
        switch lastTry {
        case .none, .saveFailed, .loansChanged: true
        case .saving, .saved: false
        }
    }

    /// The day a tap would save on.
    var day: Day {
        pickedDay ?? today
    }

    /// The date picker offers nothing after it.
    var latestDate: Date {
        clock.now
    }

    public var noteText: String {
        typedNote.text
    }

    public var isNoteRefused: Bool {
        typedNote.isRefused
    }

    /// Reads what is left, and every change in it, until the screen leaves.
    func observe() async {
        do {
            for try await ledger in loans.ledger {
                show(ledger)
            }
        } catch {
            // A read that fails after another leaves the pad as it was.
            guard !Task.isCancelled, lastRead == .reading else { return }
            lastRead = .failed
            failedReads += 1
        }
    }

    /// "Reintentar".
    func readAgain() {
        lastRead = .reading
        readAttempt += 1
    }

    func dayChanged() {
        today = Day(clock.now, in: timeZone)
    }

    func press(_ key: AmountKeypadKey) {
        edit { $0.press(key) }
    }

    func clear() {
        edit { $0.clear() }
    }

    /// "Todo".
    func fillWithEverything() {
        fill(with: shownLoans?.balance.open)
    }

    /// "La mitad".
    func fillWithHalf() {
        fill(with: shownLoans?.half)
    }

    func pick(_ method: PaymentMethod) {
        guard acceptsTaps else { return }
        self.method = method
    }

    func pickDay(_ day: Day) {
        guard acceptsTaps else { return }
        pickedDay = day
    }

    public func changeNote(to text: String) {
        guard acceptsTaps else { return }
        typedNote.change(to: text)
    }

    public func closeNote() {
        typedNote.close()
    }

    /// The Payments this tap saved, one for each debt it reached, or nil when it saved nothing.
    func save() async -> [Payment]? {
        guard acceptsTaps, let loansToPay else { return nil }
        lastTry = .saving(to: loansToPay)
        let draft = PaymentDraft(
            amount: typedAmount.amount,
            method: method,
            note: typedNote.note,
            moment: LoanMoment(day: pickedDay, kept: undonePaidAt)
        )
        do {
            let payments = try await loans.add(draft, to: loansToPay)
            lastTry = .saved(to: loansToPay)
            return payments
        } catch .changedSinceShown {
            await readNow()
            lastTry = .loansChanged
            return nil
        } catch {
            lastTry = Task.isCancelled ? .none : .saveFailed
            return nil
        }
    }

    /// Nil when the Amount typed cannot be saved.
    private var loansToPay: PersonLoans? {
        guard let shownLoans, !shownLoans.parts(of: typedAmount.amount).isEmpty else { return nil }
        return shownLoans
    }

    /// The change that stopped the save may not have been told to `observe()` yet.
    private func readNow() async {
        do {
            for try await ledger in loans.ledger {
                show(ledger)
                return
            }
        } catch {
            // The pad stays as it was, and the next try is checked again.
        }
    }

    private func show(_ ledger: LoanLedger) {
        person = ledger.person(person.key) ?? person
        lastRead = .ready(ledger.loans(with: person.key, direction))
    }

    private func fill(with amount: Amount?) {
        guard let amount else { return }
        edit { $0 = TypedAmount(amount) }
    }

    private func edit(_ change: (inout TypedAmount) -> Void) {
        guard acceptsTaps else { return }
        let amountBefore = typedAmount.amount
        change(&typedAmount)
        // Only a failure can be there, because a save that runs or ended well takes no taps.
        if typedAmount.amount != amountBefore { lastTry = .none }
    }
}
