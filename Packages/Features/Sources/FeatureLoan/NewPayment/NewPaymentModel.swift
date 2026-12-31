import CoreDomain
import CoreUI
import Foundation
import Observation

@Observable
public final class NewPaymentModel: NoteEditing {
    enum Phase: Equatable {
        case reading
        case ready(PersonLoans?)
        case failed
    }

    enum Answer: CaseIterable {
        case saveFailed
        case loansChanged
        case notSavedAnymore
    }

    private enum LastTry: Equatable {
        case none
        case saving(to: PersonLoans)
        case saveFailed
        case loansChanged
        case saved(to: PersonLoans)
    }

    let direction: LoanDirection
    private(set) var person: Person
    private(set) var typedAmount: TypedAmount
    private(set) var method: PaymentMethod
    private(set) var today: Day
    private(set) var readAttempt = 1
    private(set) var failedReads = 0

    private var typedNote: TypedNote
    private var pickedDay: Day?
    private var lastRead = Phase.reading
    private var lastTry = LastTry.none

    private let undonePaidAt: OccurredAt?
    private let loans: any LoanRepository
    private let clock: any WallClock
    let timeZone: TimeZone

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

    var shownLoans: PersonLoans? {
        guard case .ready(let loans) = phase else { return nil }
        return loans
    }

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

    var acceptsTaps: Bool {
        switch lastTry {
        case .none, .saveFailed, .loansChanged: true
        case .saving, .saved: false
        }
    }

    var day: Day {
        pickedDay ?? today
    }

    var latestDate: Date {
        clock.now
    }

    public var noteText: String {
        typedNote.text
    }

    public var isNoteRefused: Bool {
        typedNote.isRefused
    }

    func observe() async {
        do {
            for try await ledger in loans.ledger {
                show(ledger)
            }
        } catch {
            guard !Task.isCancelled, lastRead == .reading else { return }
            lastRead = .failed
            failedReads += 1
        }
    }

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

    func fillWithEverything() {
        fill(with: shownLoans?.balance.open)
    }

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

    private var loansToPay: PersonLoans? {
        guard let shownLoans, !shownLoans.parts(of: typedAmount.amount).isEmpty else { return nil }
        return shownLoans
    }

    // The change that stopped the save may not have been told to `observe()` yet.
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
        if typedAmount.amount != amountBefore { lastTry = .none }
    }
}
