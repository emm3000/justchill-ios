import CoreDomain
import CoreUI
import Foundation
import Observation

/// Types one debt, and saves it with a tap on a Person. `docs/product/debts.md`, "The pad of a new debt".
@Observable
public final class NewLoanModel: NoteEditing, InterestEditing {
    enum Phase: Equatable {
        case reading
        /// Everybody a tap can save with, in order.
        case ready([Person])
        case failed
    }

    enum Prompt {
        case askAmount
        case missingAmount
        case askPerson
        /// On the pad that "Deshacer" brought back.
        case askPersonAgain
        case saveFailed
    }

    /// Why "Otra persona" saved nothing.
    enum Refusal {
        case personIsUser
        case saveFailed
    }

    private enum Reading {
        case waiting
        case read(LoanLedger)
        case failed
    }

    /// What came of the last tap that tried to save.
    private enum LastTap {
        case none
        case withoutAmount
        case saving
        case failed
        case saved
    }

    private(set) var direction: LoanDirection
    private(set) var typedAmount: TypedAmount
    private(set) var typedInterest: TypedInterest
    /// The name written in "Otra persona".
    private(set) var typedName = ""
    private(set) var refusal: Refusal?
    private(set) var today: Day
    /// When it changes, the screen starts `observe()` again.
    private(set) var readAttempt = 1
    /// How many failed reads the person was told of. It tells one from an equal one before it.
    private(set) var failedReads = 0

    private var typedNote: TypedNote
    /// Nil until a day is picked, so an untouched one is the day of the tap that saves.
    private var pickedDay: Day?
    private var reading = Reading.waiting
    private var lastTap = LastTap.none

    /// One for the whole pad, so that a save tried again never writes a second debt.
    private let loanID = LoanID(UUID().uuidString)
    private let undone: Loan?
    private let loans: any LoanRepository
    private let clock: any WallClock
    let timeZone: TimeZone

    /// Starts with `undone`, the debt that "Deshacer" took back: all of it but the Person, which is the question.
    /// It saves under another id, because the deleted row keeps the old one.
    public init(undone: Loan? = nil, loans: any LoanRepository, clock: any WallClock, timeZone: TimeZone) {
        self.undone = undone
        direction = undone?.direction ?? .lent
        typedAmount = undone.map { TypedAmount($0.principal) } ?? TypedAmount()
        typedInterest = TypedInterest(undone?.interest ?? .none)
        typedNote = TypedNote(undone?.note ?? "")
        pickedDay = undone.map { Day($0.lentAt) }
        self.loans = loans
        self.clock = clock
        self.timeZone = timeZone
        today = Day(clock.now, in: timeZone)
    }

    var phase: Phase {
        switch reading {
        case .waiting: .reading
        case .read(let ledger): .ready(ledger.offered(for: direction, first: undone?.person))
        case .failed: .failed
        }
    }

    var prompt: Prompt {
        guard typedAmount.amount > .zero else {
            return lastTap == .withoutAmount ? .missingAmount : .askAmount
        }
        if lastTap == .failed { return .saveFailed }
        return undone == nil ? .askPerson : .askPersonAgain
    }

    /// One save per pad: false while it runs, and after it until the pad is gone.
    var acceptsTaps: Bool {
        lastTap != .saving && lastTap != .saved
    }

    /// The known people that "Otra persona" lists for the name typed there.
    var foundPeople: [Person] {
        guard case .ready(let people) = phase else { return [] }
        return people.matching(typedName)
    }

    var isNameBlank: Bool {
        do {
            _ = try Person(typed: typedName)
            return false
        } catch {
            return error == .blankPersonName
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

    /// Reads the people, and every change in them, until the screen leaves.
    func observe() async {
        do {
            for try await ledger in loans.ledger {
                reading = .read(ledger)
            }
        } catch {
            // A read that fails after another leaves the pad as it was.
            guard !Task.isCancelled, case .waiting = reading else { return }
            reading = .failed
            failedReads += 1
        }
    }

    /// "Reintentar".
    func readAgain() {
        reading = .waiting
        readAttempt += 1
    }

    func dayChanged() {
        today = Day(clock.now, in: timeZone)
    }

    func change(to direction: LoanDirection) {
        guard acceptsTaps else { return }
        self.direction = direction
    }

    func press(_ key: AmountKeypadKey) {
        edit { $0.press(key) }
    }

    func clear() {
        edit { $0.clear() }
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

    func changeInterest(to text: String) {
        // A refused field is put back to the old text, and the refusal has to outlive that.
        guard acceptsTaps, text != typedInterest.text else { return }
        typedInterest.change(to: text)
    }

    /// The percentage stays, written as everywhere else, and what did not fit is forgotten.
    func closeInterest() {
        typedInterest = TypedInterest(typedInterest.interest)
    }

    func changeName(to name: String) {
        guard acceptsTaps, name != typedName else { return }
        typedName = name
        refusal = nil
    }

    /// The day, the note or the Interest. The failure of the last tap was read by then.
    func openDetail() {
        forgetFailure()
    }

    /// False when there is no Amount yet, and then it does not open.
    func openOtherPerson() -> Bool {
        guard acceptsTaps else { return false }
        guard typedAmount.amount > .zero else {
            lastTap = .withoutAmount
            return false
        }
        forgetFailure()
        return true
    }

    /// The button of "Otra persona". Nil when it saved nothing.
    func saveWithTypedName() async -> Loan? {
        guard acceptsTaps else { return nil }
        do {
            return await save(with: try Person(typed: typedName))
        } catch {
            refusal = error == .personIsUser ? .personIsUser : nil
            return nil
        }
    }

    /// The debt this tap saved, or nil when it saved nothing.
    func save(with person: Person) async -> Loan? {
        guard acceptsTaps else { return nil }
        guard typedAmount.amount > .zero else {
            lastTap = .withoutAmount
            return nil
        }
        lastTap = .saving
        refusal = nil
        let draft = LoanDraft(
            id: loanID,
            direction: direction,
            person: person,
            principal: typedAmount.amount,
            interest: typedInterest.interest,
            note: typedNote.note,
            moment: LoanMoment(day: pickedDay, kept: undone?.lentAt)
        )
        do {
            let loan = try await loans.add(draft)
            lastTap = .saved
            return loan
        } catch {
            guard !Task.isCancelled else {
                lastTap = .none
                return nil
            }
            lastTap = .failed
            refusal = .saveFailed
            return nil
        }
    }

    private func edit(_ change: (inout TypedAmount) -> Void) {
        guard acceptsTaps else { return }
        change(&typedAmount)
        if lastTap == .withoutAmount, typedAmount.amount > .zero {
            lastTap = .none
        }
    }

    private func forgetFailure() {
        refusal = nil
        if lastTap == .failed { lastTap = .none }
    }
}
