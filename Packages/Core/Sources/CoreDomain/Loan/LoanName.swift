/// How a Loan is named beside another thing.
public enum LoanName: Hashable, Sendable {
    case note(String)
    /// Another Loan told with it has the same note.
    case noteAndDay(String, Day)
    /// It has no note.
    case day(Day)
}

extension Loan {
    private static let longestName = 40

    /// The whole note on one line. Nil with no note.
    public var noteOnOneLine: String? {
        let line = note.withSingleSpaces
        return line.isEmpty ? nil : line
    }

    public var name: LoanName {
        guard let line = noteOnOneLine else { return .day(Day(lentAt)) }
        guard line.count > Self.longestName else { return .note(line) }
        return .note(String(line.prefix(Self.longestName)).withoutOuterSpaces + "…")
    }

    /// Its name among the Loans told together, itself included: two with the same note add their day.
    public func name(among told: [Loan]) -> LoanName {
        guard case .note(let note) = name else { return name }
        let isRepeated = told.contains { $0.id != id && $0.name == name }
        return isRepeated ? .noteAndDay(note, Day(lentAt)) : name
    }
}
