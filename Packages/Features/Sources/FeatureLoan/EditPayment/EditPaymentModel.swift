import CoreDomain
import CoreUI
import Foundation
import Observation

@Observable
public final class EditPaymentModel: NoteEditing {
    enum Phase: Equatable {
        case loading
        case loaded(EditedPayment)
        case gone
        case failed
    }

    enum Answer: Equatable {
        case aboveRoom(Amount, in: Loan)
        case failed(EditFailure)
    }

    private enum Reading {
        case waiting
        case read(LoanLedger)
        case failed
    }

    private(set) var today: Day
    private(set) var readAttempt = 1
    private(set) var failedReads = 0
    private(set) var answersGiven = 0
    public private(set) var isNoteRefused = false

    private var reading = Reading.waiting
    private var isOutdated = false
    private var changes = PaymentChanges()
    private var typedNote: String?
    private var lastTry = EditTry<EditedPayment>.none

    private let paymentID: PaymentID
    private let loans: any LoanRepository
    private let clock: any WallClock
    let timeZone: TimeZone

    public init(paymentID: PaymentID, loans: any LoanRepository, clock: any WallClock, timeZone: TimeZone) {
        self.paymentID = paymentID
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
            return EditedPayment(paymentID, in: ledger, changes: changes).map { .loaded($0) } ?? .gone
        case .failed: return .failed
        }
    }

    var edited: EditedPayment? {
        if case .loaded(let edited) = phase { edited } else { nil }
    }

    var hasChanges: Bool {
        edited?.hasChanges ?? false
    }

    var canSave: Bool {
        guard let edited else { return false }
        return edited.hasChanges && !edited.isAboveRoom
    }

    var acceptsTaps: Bool {
        lastTry.kept == nil
    }

    var answer: Answer? {
        guard let edited else { return nil }
        if lastTry.failure == .deleteFailed { return .failed(.deleteFailed) }
        if edited.isAboveRoom { return .aboveRoom(edited.room, in: edited.loan.loan) }
        return lastTry.failure.map { .failed($0) }
    }

    public var noteText: String {
        typedNote ?? edited?.note ?? ""
    }

    var latestDate: Date {
        clock.now
    }

    var pickedDate: Date {
        guard let edited else { return latestDate }
        return min(edited.day.noon(in: timeZone), latestDate)
    }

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

    func readAgain() {
        reading = .waiting
        readAttempt += 1
    }

    func readAgainIfOutdated() {
        guard isOutdated else { return }
        isOutdated = false
        readAttempt += 1
    }

    func dayChanged() {
        today = Day(clock.now, in: timeZone)
    }

    func changeAmount(to amount: Amount) {
        guard amount > .zero else { return }
        edit { $0.amount = amount }
    }

    func pick(_ method: PaymentMethod) {
        edit { $0.method = method }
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

    func forgetChanges() {
        edit { $0 = PaymentChanges() }
    }

    func save() async -> Bool {
        guard acceptsTaps, canSave, let edited else { return false }
        readAgainIfOutdated()
        lastTry = .writing(edited)
        do {
            try await loans.edit(edited.stored, with: edited.changes)
            lastTry = .done(edited)
            return true
        } catch {
            await settle(error, as: .saveFailed)
            return false
        }
    }

    func delete() async -> DeletedPayment? {
        guard acceptsTaps, let edited else { return nil }
        readAgainIfOutdated()
        lastTry = .writing(edited)
        do {
            let deleted = try await loans.delete(paymentID)
            lastTry = .done(edited)
            return deleted
        } catch {
            await settle(error, as: .deleteFailed)
            return nil
        }
    }

    private func edit(_ edit: (inout PaymentChanges) -> Void) {
        guard acceptsTaps, let stored = edited?.stored else { return }
        readAgainIfOutdated()
        var edited = changes
        edit(&edited)
        edited = edited.differing(from: stored)
        guard edited != changes else { return }
        changes = edited
        lastTry = .none
        countAnswer()
    }

    private func settle(_ error: DomainError, as failure: EditFailure) async {
        switch error {
        case .changedSinceShown, .paymentAboveRemaining:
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
        if let stored = ledger.loan(paidWith: paymentID)?.payment(paymentID) {
            changes = changes.differing(from: stored)
        } else {
            forgetEverything()
        }
        if answer != answerBefore { countAnswer() }
    }

    private func forgetEverything() {
        changes = PaymentChanges()
        closeNote()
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
