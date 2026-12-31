import CoreDomain
import Foundation

/// Keeps what the open pad holds in a file, so that the pad comes back if the system closes the app.
/// It is not part of the ledger. `docs/product/amount-pad.md`, "If the system closes the app".
public struct UnsavedMovementStore {
    private let file: URL

    public init(file: URL) {
        self.file = file
    }

    /// False when the app closed with the pad open.
    public var isEmpty: Bool {
        load() == nil
    }

    /// Nil too when the file cannot be read: the pad then starts empty.
    func load() -> UnsavedMovement? {
        guard let data = try? Data(contentsOf: file),
            let stored = try? JSONDecoder().decode(StoredMovement.self, from: data)
        else { return nil }
        return UnsavedMovement(stored)
    }

    /// A failure is not said: the open pad still works, it only would not come back.
    func keep(_ unsaved: UnsavedMovement) {
        try? JSONEncoder().encode(StoredMovement(unsaved)).write(to: file, options: .atomic)
    }

    func forget() {
        try? FileManager.default.removeItem(at: file)
    }
}

/// How the file is written.
private struct StoredMovement: Codable {
    struct PickedDay: Codable {
        let year: Int
        let month: Int
        let day: Int
    }

    let movementID: String
    let type: String
    let typedAmount: String
    let pickedAccountID: String?
    let pickedDay: PickedDay?
    let note: String
    let isAlreadyNoted: Bool

    init(_ unsaved: UnsavedMovement) {
        movementID = unsaved.movementID.rawValue
        type = unsaved.type.rawValue
        typedAmount = unsaved.typedAmount.shown
        pickedAccountID = unsaved.pickedAccountID?.rawValue
        pickedDay = unsaved.pickedDay.map {
            PickedDay(year: $0.month.year, month: $0.month.number, day: $0.number)
        }
        note = unsaved.noteText
        isAlreadyNoted = unsaved.isAlreadyNoted
    }
}

extension UnsavedMovement {
    fileprivate init?(_ stored: StoredMovement) {
        guard let type = MovementType(rawValue: stored.type), let note = Note(stored.note) else { return nil }
        self.init(movementID: MovementID(stored.movementID), isAlreadyNoted: stored.isAlreadyNoted)
        self.type = type
        typedAmount = TypedAmount(typing: stored.typedAmount)
        pickedAccountID = stored.pickedAccountID.map { AccountID($0) }
        if let day = stored.pickedDay {
            guard let pickedDay = try? Day(year: day.year, month: day.month, day: day.day) else { return nil }
            self.pickedDay = pickedDay
        }
        noteText = note.text
    }
}

extension TypedAmount {
    /// Presses the keys of `shown` again, so that no stored text skips the rules of typing.
    fileprivate init(typing shown: String) {
        self.init()
        for character in shown {
            if character == "." {
                enterDecimalPoint()
            } else if let digit = character.wholeNumberValue.flatMap(Digit.init) {
                enter(digit)
            }
        }
    }
}
