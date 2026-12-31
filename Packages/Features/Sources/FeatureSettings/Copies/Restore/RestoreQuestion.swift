import CoreDomain

struct RestoreQuestion: Equatable {
    enum Step {
        case waiting
        case savingFirst
        case replacing
    }

    enum Answer: Equatable {
        case changedMeanwhile
        case notSaved
        case notComparedAgain
        case notReplaced
    }

    let copy: SnapshotReading
    // The ledger whose figures are on the sheet. A Restore replaces this one and no other.
    private(set) var phone: Ledger
    private(set) var onlyOnPhone: OnlyOnPhone
    private(set) var isPhoneSaved = false
    private(set) var step = Step.waiting
    private(set) var answer: Answer?
    private(set) var answersGiven = 0

    private var savedLedger: Ledger?

    init(bringing copy: SnapshotReading, over phone: Ledger) {
        self.copy = copy
        self.phone = phone
        onlyOnPhone = OnlyOnPhone(on: phone, landing: copy.snapshot.ledger)
    }

    mutating func start(_ step: Step) {
        self.step = step
        answer = nil
    }

    mutating func finishSaving(_ end: ExportModel.CopyEnd, current: Ledger?) {
        step = .waiting
        if case .saved(let ledger) = end { savedLedger = ledger }
        let hasChanged = current.map { !$0.hasSameRows(as: phone) } ?? false
        show(current)
        if case .failed = end {
            say(.notSaved)
        } else if current == nil {
            say(.notComparedAgain)
        } else if hasChanged {
            say(.changedMeanwhile)
        }
    }

    mutating func refuseChanged(current: Ledger?) {
        step = .waiting
        savedLedger = nil
        show(current)
        say(current == nil ? .notReplaced : .changedMeanwhile)
    }

    mutating func failReplacing() {
        step = .waiting
        show(nil)
        say(.notReplaced)
    }

    // With nothing to compare, nobody knows whether the phone still holds what was saved.
    private mutating func show(_ current: Ledger?) {
        guard let current else {
            savedLedger = nil
            isPhoneSaved = false
            return
        }
        if !current.hasSameRows(as: phone) {
            phone = current
            onlyOnPhone = OnlyOnPhone(on: current, landing: copy.snapshot.ledger)
        }
        isPhoneSaved = savedLedger?.hasSameRows(as: current) ?? false
    }

    private mutating func say(_ answer: Answer) {
        self.answer = answer
        answersGiven += 1
    }
}
