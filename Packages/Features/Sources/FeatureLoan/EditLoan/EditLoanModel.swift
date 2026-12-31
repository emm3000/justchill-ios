import CoreDomain
import CoreUI
import Foundation
import Observation

/// Shows one stored debt, collects what the person changes in it, and saves or deletes it.
/// `docs/product/debts.md`, "The pages that edit".
@Observable
public final class EditLoanModel: NoteEditing, InterestEditing {
    enum Phase: Equatable {
        case loading
        case loaded(EditedLoan)
        /// It was deleted, or a copy that did not have it was brought back.
        case gone
        case failed
    }

    /// The line above the button.
    enum Answer: Equatable {
        /// The Total due would be less than what was paid of this debt.
        case belowPaid(LoanWithPayments)
        case failed(EditFailure)
    }

    private enum Reading {
        case waiting
        case read(LoanLedger)
        case failed
    }

    private(set) var today: Day
    /// When it changes, the screen starts `observe()` again.
    private(set) var readAttempt = 1
    /// How many failed reads the person was told of. It tells one from an equal one before it.
    private(set) var failedReads = 0
    /// How many answers the person was given. It tells one from an equal one before it.
    private(set) var answersGiven = 0
    public private(set) var isNoteRefused = false

    private var reading = Reading.waiting
    /// A read failed after another that did not. The next thing the person does reads again.
    private var isOutdated = false
    /// Only what differs from the stored debt.
    private var changes = LoanChanges()
    /// As typed: the spaces at its ends stay until the note is closed. Nil when nobody is typing it.
    private var typedNote: String?
    /// Nil when nobody is typing it.
    private var openInterest: TypedInterest?
    private var lastTry = EditTry<EditedLoan>.none

    private let loanID: LoanID
    private let loans: any LoanRepository
    private let clock: any WallClock
    let timeZone: TimeZone

    public init(loanID: LoanID, loans: any LoanRepository, clock: any WallClock, timeZone: TimeZone) {
        self.loanID = loanID
        self.loans = loans
        self.clock = clock
        self.timeZone = timeZone
        today = Day(clock.now, in: timeZone)
    }

    var phase: Phase {
        if let kept = lastTry.kept { return .loaded(kept) }
        switch reading {
        case .waiting: return .loading
        case .read(let ledger):
            guard let stored = ledger.loan(loanID) else { return .gone }
            return .loaded(EditedLoan(stored: stored, changes: changes))
        case .failed: return .failed
        }
    }

    /// Only when `phase` is `.loaded`.
    var edited: EditedLoan? {
        if case .loaded(let edited) = phase { edited } else { nil }
    }

    var hasChanges: Bool {
        edited?.hasChanges ?? false
    }

    var canSave: Bool {
        guard let edited else { return false }
        return edited.hasChanges && !edited.isBelowPaid
    }

    /// False while it saves or deletes, and after it until the page is gone.
    var acceptsTaps: Bool {
        lastTry.kept == nil
    }

    /// The first that applies, in the order of the document.
    var answer: Answer? {
        guard let edited else { return nil }
        if lastTry.failure == .deleteFailed { return .failed(.deleteFailed) }
        if edited.isBelowPaid { return .belowPaid(edited.stored) }
        return lastTry.failure.map { .failed($0) }
    }

    /// The known people, with the one on the page first and written as it is there.
    var people: [Person] {
        guard case .read(let ledger) = reading, let shown = edited?.person, let direction = edited?.direction else {
            return []
        }
        return ledger.offered(for: direction, first: shown).map { $0.key == shown.key ? shown : $0 }
    }

    public var noteText: String {
        typedNote ?? edited?.note ?? ""
    }

    var typedInterest: TypedInterest {
        openInterest ?? TypedInterest(edited?.interest ?? .none)
    }

    /// The date picker offers nothing after it.
    var latestDate: Date {
        clock.now
    }

    /// Where the date picker opens. A debt dated after today opens it on today.
    var pickedDate: Date {
        guard let edited else { return latestDate }
        return min(edited.day.noon(in: timeZone), latestDate)
    }

    /// Reads the debt, and every change in it, until the screen leaves.
    func observe() async {
        do {
            for try await ledger in loans.ledger {
                receive(ledger)
            }
        } catch {
            guard !Task.isCancelled else { return }
            showFailure()
        }
    }

    /// "Reintentar".
    func readAgain() {
        reading = .waiting
        readAttempt += 1
    }

    /// Called with each thing the person does, because a read that failed later is not said.
    func readAgainIfOutdated() {
        guard isOutdated else { return }
        isOutdated = false
        readAttempt += 1
    }

    func dayChanged() {
        today = Day(clock.now, in: timeZone)
    }

    /// Zero is no Amount: the page keeps the one it had.
    func changePrincipal(to amount: Amount) {
        guard amount > .zero else { return }
        edit { $0.principal = amount }
    }

    /// One of `people`. The Person that the debt already has goes back to how it is stored.
    func pick(_ person: Person) {
        guard let edited, person != edited.person else { return }
        let isItsOwn = person.key == edited.stored.loan.person.key
        edit { $0.person = isItsOwn ? nil : person }
    }

    /// The name written in "Otra persona". False when it is refused: "Tú" is never the other person.
    func pick(typed name: String) -> Bool {
        guard case .read(let ledger) = reading, let edited else { return false }
        do {
            let typed = try Person(typed: name)
            // Its own Person, written in another way, changes the spelling of this debt.
            let isItsOwn = typed.key == edited.stored.loan.person.key
            edit { $0.person = isItsOwn ? typed : ledger.person(typed.key) ?? typed }
            return true
        } catch {
            return false
        }
    }

    func pickDay(_ day: Day) {
        edit { $0.day = day }
    }

    public func changeNote(to text: String) {
        // A refused field is put back to the old text, and the refusal has to outlive that.
        guard acceptsTaps, edited != nil, text != noteText else { return }
        let note = Note(text, replacing: noteText)
        isNoteRefused = note == nil
        guard let note else { return }
        typedNote = text
        edit { $0.note = note }
    }

    public func closeNote() {
        typedNote = nil
        isNoteRefused = false
    }

    func changeInterest(to text: String) {
        // A refused field is put back to the old text, and the refusal has to outlive that.
        guard acceptsTaps, edited != nil, text != typedInterest.text else { return }
        var typed = typedInterest
        typed.change(to: text)
        openInterest = typed
        edit { $0.interest = typed.interest }
    }

    func closeInterest() {
        openInterest = nil
    }

    /// "Dejar como estaba".
    func forgetChanges() {
        edit { $0 = LoanChanges() }
    }

    /// True when it was saved, and the page has to go.
    func save() async -> Bool {
        guard acceptsTaps, canSave, let edited else { return false }
        readAgainIfOutdated()
        lastTry = .writing(edited)
        do {
            try await loans.edit(edited.stored.loan, with: edited.changes)
            lastTry = .done(edited)
            return true
        } catch {
            await settle(error, as: .saveFailed)
            return false
        }
    }

    /// What was deleted, without the changes on the page. Nil when it was not deleted.
    func delete() async -> DeletedLoan? {
        guard acceptsTaps, let edited else { return nil }
        readAgainIfOutdated()
        lastTry = .writing(edited)
        do {
            let deleted = try await loans.delete(loanID)
            lastTry = .done(edited)
            return deleted
        } catch {
            await settle(error, as: .deleteFailed)
            return nil
        }
    }

    private func edit(_ edit: (inout LoanChanges) -> Void) {
        guard acceptsTaps, let stored = edited?.stored else { return }
        readAgainIfOutdated()
        var edited = changes
        edit(&edited)
        edited = edited.differing(from: stored.loan)
        guard edited != changes else { return }
        changes = edited
        lastTry = .none
        countAnswer()
    }

    private func settle(_ error: DomainError, as failure: EditFailure) async {
        switch error {
        case .changedSinceShown, .totalDueBelowPaid:
            // The change that refused it may not have been told to `observe()` yet.
            await readNow()
            lastTry = .none
            guard phase != .gone else { return }
            lastTry = .failed(failure == .deleteFailed ? .deleteFailed : .changedElsewhere)
        case .occurredAfterToday:
            lastTry = .failed(.dayNotReached)
        default:
            lastTry = Task.isCancelled ? .none : .failed(failure)
        }
        countAnswer()
    }

    private func readNow() async {
        do {
            for try await ledger in loans.ledger {
                receive(ledger)
                return
            }
        } catch {
            isOutdated = true
        }
    }

    private func receive(_ ledger: LoanLedger) {
        let answerBefore = answer
        reading = .read(ledger)
        isOutdated = false
        if let stored = ledger.loan(loanID) {
            changes = changes.differing(from: stored.loan)
        } else {
            forgetEverything()
        }
        if answer != answerBefore { countAnswer() }
    }

    /// It is not there any more. If it comes back, it shows as it is stored.
    private func forgetEverything() {
        changes = LoanChanges()
        closeNote()
        closeInterest()
        if acceptsTaps { lastTry = .none }
    }

    private func countAnswer() {
        if answer != nil { answersGiven += 1 }
    }

    private func showFailure() {
        if case .read = reading {
            isOutdated = true
        } else {
            reading = .failed
            failedReads += 1
        }
    }
}
